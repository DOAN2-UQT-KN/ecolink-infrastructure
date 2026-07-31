locals {
  user_data = templatefile("${path.module}/templates/user-data.sh.tftpl", {
    argocd_repo_url      = var.argocd_repo_url
    argocd_repo_revision = var.argocd_repo_revision
    letsencrypt_email    = var.letsencrypt_email
    argocd_host          = var.argocd_host
    project_name         = var.project_name
  })
}

resource "aws_instance" "k3s" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = var.ssh_key_name
  subnet_id                   = element(data.aws_subnets.default.ids, 0)
  vpc_security_group_ids      = [aws_security_group.k3s.id]
  associate_public_ip_address = true
  user_data                   = local.user_data
  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = var.root_volume_size_gb
    encrypted   = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = "${var.project_name}-k3s"
  }
}

resource "aws_ebs_volume" "data" {
  availability_zone = aws_instance.k3s.availability_zone
  size              = var.data_volume_size_gb
  type              = "gp3"
  encrypted         = true

  tags = {
    Name = "${var.project_name}-k3s-data"
  }
}

resource "aws_volume_attachment" "data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data.id
  instance_id = aws_instance.k3s.id
}
