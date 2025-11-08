terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = "us-east-1"
}

# Set up VPC and IGW
# VPC
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "main-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "gateway" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-igw"
  }
}

# One public and one private subnets in one availability zone
# Public Subnet in AZ1
resource "aws_subnet" "public_az1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-az1"
  }
}

# Private Subnet in AZ1
resource "aws_subnet" "private_az1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "private-subnet-az1"
  }
}

# One public and one private subnets in another availability zone
# Public Subnet in AZ2
resource "aws_subnet" "public_az2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.3.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-az2"
  }
}

# Private Subnet in AZ2
resource "aws_subnet" "private_az2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "private-subnet-az2"
  }
}

# Public Route Table
resource "aws_route_table" "public-route-table" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gateway.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# Associate the 2 Public Subnets with the Public Route Table
resource "aws_route_table_association" "public_az1" {
  subnet_id      = aws_subnet.public_az1.id
  route_table_id = aws_route_table.public-route-table.id
}

resource "aws_route_table_association" "public_az2" {
  subnet_id      = aws_subnet.public_az2.id
  route_table_id = aws_route_table.public-route-table.id
}

# Web servers security group opens port 80 from anywhere
# Web Server Security Group 
resource "aws_security_group" "web-servers-sg" {
  name        = "web-servers-sg"
  description = "Security group for the web servers"
  vpc_id      = aws_vpc.main.id

  # HTTP port 80 from anywhere
  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "web-servers-sg"
  }
}

# Launch one EC2 instance in each public subnet
# The name of the EC2 instances are from input variables "instance1_name"and "instance2_name"

# EC2 Instance in Public Subnet AZ1
resource "aws_instance" "web-server-az1" {
  ami                    = "ami-0453ec754f44f9a4a"
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_az1.id
  vpc_security_group_ids = [aws_security_group.web-servers-sg.id]

  tags = {
    Name = var.instance1_name
  }
}

# EC2 Instance in Public Subnet AZ2
resource "aws_instance" "web-server-az2" {
  ami                    = "ami-0453ec754f44f9a4a"
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_az2.id
  vpc_security_group_ids = [aws_security_group.web-servers-sg.id]

  tags = {
    Name = var.instance2_name
  }
}

# RDS instance's security group opens port 3306 to only web servers' security group
# RDS Security Group
resource "aws_security_group" "rds-sg" {
  name        = "rds-sg"
  description = "Security group for RDS MySQL instance"
  vpc_id      = aws_vpc.main.id

  # MySQL port from web servers only
  ingress {
    description     = "RDS from web servers"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.web-servers-sg.id]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rds-sg"
  }
}

# A RDS instance with MySQL engine with all private subnets as its subnet group.

# RDS Subnet Group
resource "aws_db_subnet_group" "main-db-subnet-group" {
  name       = "main-db-subnet-group"
  subnet_ids = [aws_subnet.private_az1.id, aws_subnet.private_az2.id]

  tags = {
    Name = "main-db-subnet-group"
  }
}

# RDS Instance with MySQL
resource "aws_db_instance" "mysql-rds-instance" {
  identifier             = "main-mysql-db"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "mydb"
  username               = "foo"
  password               = "foobarbaz"
  db_subnet_group_name   = aws_db_subnet_group.main-db-subnet-group.name
  vpc_security_group_ids = [aws_security_group.rds-sg.id]
  skip_final_snapshot    = true
  publicly_accessible    = false

  tags = {
    Name = "main-mysql-db"
  }
}