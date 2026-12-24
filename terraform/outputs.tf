output "instance_public_ip" {
  description = "Public IP of the QA test runner instance"
  value       = aws_instance.qa_test_runner.public_ip
}

output "ssh_command" {
  description = "Command to SSH into the instance"
  value       = "ssh -i ${var.key_pair_name}.pem ubuntu@${aws_instance.qa_test_runner.public_ip}"
}

output "s3_report_bucket" {
  description = "S3 bucket name where test reports are stored"
  value       = aws_s3_bucket.test_reports.bucket
}
