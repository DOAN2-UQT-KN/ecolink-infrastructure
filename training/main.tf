# Fargate job behind the admin "Train" button. Own state, like ../dns: applying the main stack can
# replace the EC2 node (new AMI or user_data), which must never be a side effect of changing this job.

data "aws_caller_identity" "current" {}

data "aws_iam_role" "k3s" {
  name = "${var.project_name}-k3s-ec2" # created in ../ec2.tf
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

resource "aws_ecs_cluster" "training" {
  name = "${var.project_name}-training"
}

resource "aws_cloudwatch_log_group" "training" {
  name              = "/ecs/${var.project_name}-risk-training"
  retention_in_days = 30
}

# The job calls out to Docker Hub and the API; nothing connects to it.
resource "aws_security_group" "training" {
  name        = "${var.project_name}-risk-training"
  description = "Risk training job (outbound only)"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Used by ECS itself to write the logs. The job has no AWS permissions of its own (no task role).
resource "aws_iam_role" "execution" {
  name = "${var.project_name}-risk-training-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "execution_logs" {
  name = "write-logs"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource = "${aws_cloudwatch_log_group.training.arn}:*"
    }]
  })
}

resource "aws_ecs_task_definition" "training" {
  family                   = "${var.project_name}-risk-training"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  # incident-service adds RUN_ID and TRAINING_API_KEY for each run.
  container_definitions = jsonencode([{
    name        = "risk-training"
    image       = var.image
    essential   = true
    environment = [{ name = "API_URL", value = var.api_url }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.training.name
        awslogs-region        = var.aws_region
        awslogs-stream-prefix = "run"
      }
    }
  }])
}

# Lets the k3s node start this job, and nothing else.
resource "aws_iam_role_policy" "start_training" {
  name = "start-risk-training"
  role = data.aws_iam_role.k3s.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = "ecs:RunTask"
        Resource  = "arn:aws:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:task-definition/${aws_ecs_task_definition.training.family}:*"
        Condition = { ArnEquals = { "ecs:cluster" = aws_ecs_cluster.training.arn } }
      },
      {
        Effect    = "Allow"
        Action    = "iam:PassRole"
        Resource  = aws_iam_role.execution.arn
        Condition = { StringEquals = { "iam:PassedToService" = "ecs-tasks.amazonaws.com" } }
      },
    ]
  })
}
