# The name of the EC2 instances are from input variables "instance1_name" and "instance2_name"

variable "instance1_name" {
  description = "Name for first EC2 instance"
  type        = string
}

variable "instance2_name" {
  description = "Name for second EC2 instance"
  type        = string
}