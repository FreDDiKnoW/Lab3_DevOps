terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "local" {
    path = "terraform.tfstate"
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "web_sg" {
  name        = "web-server-sg"
  description = "Allow HTTP and SSH"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "app_sg" {
  name        = "app-server-sg"
  description = "Allow 8080 only from web_server"

  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "web_server" {
  ami           = "ami-0ec10929233384c7f" # Твій Ubuntu 24.04
  instance_type = "t3.micro"
  key_name      = "fedir-devops-key" # Твій ключ з минулої лаби
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  tags = { Name = "web_server" }
}

resource "aws_instance" "app_server" {
  ami           = "ami-0ec10929233384c7f"
  instance_type = "t3.micro"
  key_name      = "fedir-devops-key"
  vpc_security_group_ids = [aws_security_group.app_sg.id]

  tags = { Name = "app" }
}

data "aws_route53_zone" "selected" {
  name = "labdev.pp.ua."
}

resource "aws_route53_record" "web_dns" {
  zone_id = data.aws_route53_zone.selected.zone_id
  name    = "web.labdev.pp.ua"
  type    = "A"
  ttl     = "300"
  records = [aws_instance.web_server.public_ip]
}

resource "aws_route53_record" "app_dns" {
  zone_id = data.aws_route53_zone.selected.zone_id
  name    = "app.labdev.pp.ua"
  type    = "A"
  ttl     = "300"
  records = [aws_instance.app_server.public_ip]
}