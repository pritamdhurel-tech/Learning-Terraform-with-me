# key pair (login)

resource "aws_key_pair" "deployer" {
    key_name = "remote-backup-ec2-key"
    public_key = file("remote-backup-ec2-key.pub")

}

# custom VPC

resource "aws_vpc" "custom-vpc" {
    cidr_block = "10.0.0.0/16"

    enable_dns_support = true
    enable_dns_hostnames = true

    tags = {
      Name = "custom-VPC"
    }
  
}


# subnet 

resource "aws_subnet" "mySubnet" {
    vpc_id = aws_vpc.custom-vpc.id
    cidr_block = "10.0.0.0/24"
    availability_zone = "ap-south-1a"

    map_public_ip_on_launch = true

    tags = {
      Name = "Public-subnet"
    }
  
}

# Internet gateway (igw)

resource "aws_internet_gateway" "myInternetGateway" {

    vpc_id = aws_vpc.custom-vpc.id

    tags = {
      Name = "Internet-Gateway"
    }
  
}

# Route Table

resource "aws_route_table" "myRouteTable" {
    vpc_id = aws_vpc.custom-vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.myInternetGateway.id
    }

    tags = {
      Name = "Public-Route-Table"
    }
  
}

# Associated Route table with the subnet 

resource "aws_route_table_association" "association" {
    subnet_id = aws_subnet.mySubnet.id
    route_table_id = aws_route_table.myRouteTable.id

  
}

# Security Groups

resource "aws_security_group" "my-Security-Group" {
    name = "automate-sg"
    description = "This will add a TF generated security group"
    vpc_id = aws_vpc.custom-vpc.id # ( interpolation)

    # inbound rules
    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        description = "TO allow ssh into the server "
        cidr_blocks = ["0.0.0.0/0"]
    }

    ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        description = "TO open the port for allowing HTTP communication."
        cidr_blocks = ["0.0.0.0/0"]
    }

    ingress {
        from_port = 8000
        to_port = 8000
        protocol = "tcp"
        description = "To allow application layer communication"
        cidr_blocks = ["0.0.0.0/0"]
    }

    # outbound rules
    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        description = "This helps to allow all ports to open to outside"
        cidr_blocks = ["0.0.0.0/0"]
    }

    tags = {
      Name = "automate-sg"
    }
}


# Ec2 instance

resource "aws_instance" "myInstance" {
    ami = var.ec2_ami_id

    for_each = tomap({
        terraform-automate-micro-instance = "t2.micro"
        terraform-automate-medium-instance = "t2.medium"
    })
    instance_type = each.value

    key_name = aws_key_pair.deployer.id

    subnet_id = aws_subnet.mySubnet.id

    vpc_security_group_ids = [aws_security_group.my-Security-Group.id]

    associate_public_ip_address = true

    depends_on = [ aws_security_group.my-Security-Group , aws_key_pair.deployer ]


    # storage
    root_block_device {
      volume_size = var.env == "prod" ? 20 : var.ec2_default_volume_size
      volume_type = var.ec2_volume_type
    }

    tags = {
        Name = each.key
    }

}

