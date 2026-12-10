

# Environment of the infrastructure
variable "env" {
    description = "This is the environment of the infrastructure"
    type = string

    validation {
    condition     = contains(["dev", "stg", "prd"], var.env)
    error_message = "Environment must be one of: dev, stg, prd."
  }
  
}

# Ec2 variables
variable "ec2_ami_id" {
  description = "AMI ID for the EC2 instances"
  type        = string

  validation {
    condition     = startswith(var.ec2_ami_id, "ami-")
    error_message = "AMI ID must start with 'ami-'."
  }
}

variable "instance_count" {
    description = "This is the instance count such as for dev its may 1 and for production it may be 2"
    type = number
  
}

variable "instance_type" {
    description = "This is the instance type that will be deployed on the server"
    type = string

    validation {
      condition = can(regex("^t[23]\\.", var.instance_type))
      error_message = "Instance type must be a t2 or t3 family instance."
    }
}

variable "ec2_volume_type" {
    description = "This is the root block volume type for ec2 server"
    type = string

    validation {
      condition = contains(
        ["gp3", "gp3a", "gp2", "io1", "io2", "io2a"], var.ec2_volume_type
      )
      error_message = "Please use valid rot volume type such as 'gp3', 'gp2', 'io1', 'io2' "
    }
  
}

# VPC variables
variable "vpc_cidr_block" {
    description = "This is the range of Cidr block for VPC"
    type = string

    validation {
      condition = can(cidrnetmask(var.vpc_cidr_block))
      error_message = "Please enter a valid cidr block for VPC"
    }
  
}


variable "cidr_block" {
    description = "This is the range of Cidr block for subnets 1"
    type = list(string)
  
}


# Subnet 
variable "subnet_availability_zone" {
    description = "This is the availability zone for subnet 1"
    type = list(string)
  
}
