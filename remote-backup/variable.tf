variable "ec2_ami_id" {
    default = "ami-0cd977c8141478382"
    type = string
  
}


variable "ec2_instance_type" {
    default = "t2.micro"
    type = string
  
}

variable "ec2_default_volume_size" {
    default = 8
    type = number
  
}

variable "ec2_volume_type" {
    default = "gp3"
    type = string
  
}

variable "env" {
    default = "dev"
    type = string
  
}