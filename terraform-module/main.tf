# Use a data source instead of hardcoding AMI IDs.
# AMI IDs differ by region and change over time — a data source
# always fetches the latest available image automatically.
data "aws_ami" "ubuntu" {
  owners      = ["099720109477"]
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/*amd64*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# dev
module "dev-app" {
  source        = "./infra-app"
  
  instance_count = 1
  env        = "dev"
  instance_type = "t2.micro"
  ec2_ami_id           = data.aws_ami.ubuntu.id
  ec2_volume_type = "gp3"
  vpc_cidr_block = "10.0.0.0/16"
  cidr_block = ["10.0.1.0/24"]
  subnet_availability_zone = ["ap-south-1a"]

}

# prd
module "prd-app" {
  source        = "./infra-app"
  
  instance_count = 2
  env        = "prd"
  instance_type = "t2.medium"
  ec2_ami_id           = data.aws_ami.ubuntu.id
  ec2_volume_type = "gp3"
  vpc_cidr_block = "172.16.0.0/16"
  cidr_block = ["172.16.1.0/24", "172.16.2.0/24"]
  subnet_availability_zone = ["ap-south-1a", "ap-south-1b"]
}

# stg
module "stg-app" {
  source        = "./infra-app"
  
  instance_count = 1
  env        = "stg"
  instance_type = "t2.nano"
  ec2_ami_id           = data.aws_ami.ubuntu.id
  ec2_volume_type = "gp3"
  vpc_cidr_block = "10.0.0.0/16"
  cidr_block = ["10.0.1.0/24"]
  subnet_availability_zone = ["ap-south-1a"]

}

# Output for Dev
output "dev_infra_app_public_ips" {
    value = module.dev-app.ec2_instances_Public_Ips
    description = "This helps to print development environment instances ips"
  
}

output "dev_infra_app_public_dns" {
    value = module.dev-app.ec2_instances_Public_DNS
    description = "This helps to print development environment instances Dns"
  
}

# Output for Prd
output "prd_infra_app_public_ips" {
    value = module.prd-app.ec2_instances_Public_Ips
    description = "This helps to print production environment instances ips"
  
}

output "prd_infra_app_public_dns" {
    value = module.prd-app.ec2_instances_Public_DNS
    description = "This helps to print production environment instances Dns"
  
}

# Output for Stg
output "stg_infra_app_public_ips" {
    value = module.stg-app.ec2_instances_Public_Ips
    description = "This helps to print staging environment instances ips"
  
}

output "stg_infra_app_public_dns" {
    value = module.stg-app.ec2_instances_Public_DNS
    description = "This helps to print staging environment instances Dns"
  
}