terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

provider "aws" {
  region = "eu-north-1"
}

variable "my_ip" { type = string }

data "aws_vpc" "default" {
  default = true
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_security_group" "k3s" {
  name   = "shortener-k3s"
  vpc_id = data.aws_vpc.default.id

  dynamic "ingress" {
    for_each = { 22 = "0.0.0.0/0", 6443 = var.my_ip, 80 = "0.0.0.0/0", 443 = "0.0.0.0/0" }
    content {
      from_port   = tonumber(ingress.key)
      to_port     = tonumber(ingress.key)
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_key_pair" "main" {
  key_name   = "shortener"
  public_key = file(pathexpand("~/.ssh/shortener.pub"))
}

resource "aws_instance" "k3s" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "m7i-flex.large"
  key_name                    = aws_key_pair.main.key_name
  vpc_security_group_ids      = [aws_security_group.k3s.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = { Name = "shortener-k3s" }
}

output "public_ip" {
  value = aws_instance.k3s.public_ip
}
