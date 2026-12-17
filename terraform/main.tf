terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  # Every resource this provider creates gets these tags.
  default_tags {
    tags = {
      Cohort    = "CS406BKK-2026"
      Owner     = var.owner
      Project   = "deployment-to-cloud"
      ManagedBy = "terraform"
    }
  }
}

# Use the default VPC, as the challenge asks.
data "aws_vpc" "default" {
  default = true
}

# Latest Ubuntu 24.04 LTS (amd64) published by Canonical.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_key_pair" "deploy" {
  key_name   = "cs406-deploy"
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_security_group" "app" {
  name        = "cs406-app"
  description = "myapp on 4444, SSH for deploys"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "myapp HTTP"
    from_port   = 4444
    to_port     = 4444
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH (laptop and Jenkins)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.ssh_cidrs
  }

  # Terraform removes the default allow-all egress rule, so declare it.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.deploy.key_name
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true

  metadata_options {
    http_tokens = "required" # IMDSv2 only
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name = "cs406-app"
  }

  lifecycle {
    # most_recent AMI changes whenever Canonical publishes a new image.
    # Without this, the next apply would destroy and recreate the instance.
    ignore_changes = [ami]
  }
}
