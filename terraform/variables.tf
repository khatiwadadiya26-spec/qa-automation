#Asking which data center location to build in. 
variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

#Asking how big the virtual server should be.
variable "instance_type" {
  description = "EC2 instance type for the test runner"
  type        = string
  default     = "t2.micro"
}

#We kept nothing so terraform will ask us to type it out.
variable "key_pair_name" {
  description = "Name of an existing EC2 key pair for SSH access"
  type        = string
}

#Asking what IP are allowed to log into the server. This is a security issue i made, since everyone can now connect, normally we dont keep 0.0.0.0/0
variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into the instance"
  type        = string
  default     = "0.0.0.0/0"
}

#The prefix used to label the stuff.
variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "qa-automation"
}
