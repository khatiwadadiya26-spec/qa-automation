# Getting the latest Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Security group: SSH in, all traffic out
resource "aws_security_group" "qa_runner_sg" {
  name_prefix = "${var.project_name}-sg-"
  description = "Allow SSH access for QA test runner"

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-sg"
    Purpose = "qa-test-runner"
  }
}

# S3 bucket to store test reports
resource "aws_s3_bucket" "test_reports" {
  bucket_prefix = "${var.project_name}-reports-"

  tags = {
    Name    = "${var.project_name}-reports"
    Purpose = "qa-test-runner"
  }
}

resource "aws_s3_bucket_ownership_controls" "test_reports_ownership" {
  bucket = aws_s3_bucket.test_reports.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

# IAM role for the EC2 instance
resource "aws_iam_role" "qa_runner_role" {
  name_prefix = "${var.project_name}-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "qa_runner_s3_policy" {
  name_prefix = "${var.project_name}-s3-policy-"
  role        = aws_iam_role.qa_runner_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:PutObject",
        "s3:GetObject",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.test_reports.arn,
        "${aws_s3_bucket.test_reports.arn}/*"
      ]
    }]
  })
}

resource "aws_iam_instance_profile" "qa_runner_profile" {
  name_prefix = "${var.project_name}-profile-"
  role        = aws_iam_role.qa_runner_role.name
}

# The EC2 instance itself
resource "aws_instance" "qa_test_runner" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.qa_runner_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.qa_runner_profile.name

  user_data = templatefile("${path.module}/user_data.sh.tpl", {
    bucket_name = aws_s3_bucket.test_reports.bucket
  })

  tags = {
    Name    = "${var.project_name}-runner"
    Purpose = "automated-qa-testing"
  }
}
