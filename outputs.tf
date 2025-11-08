# The outputs should have the public IP addresses of EC2 instances and the endpoint of the RDS database

output "instance1_public_ip" {
  description = "Public IP address of the first EC2 instance"
  value       = aws_instance.web-server-az1.public_ip
}

output "instance2_public_ip" {
  description = "Public IP address of the second EC2 instance"
  value       = aws_instance.web-server-az2.public_ip
}

output "rds_endpoint" {
  description = "Endpoint of the RDS MySQL database"
  value       = aws_db_instance.mysql-rds-instance.endpoint
}