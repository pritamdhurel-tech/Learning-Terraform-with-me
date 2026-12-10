# key pair (login)

resource "aws_key_pair" "deployer" {
    key_name = "${var.env}-terra-form-ec2-key"
    public_key = file("terra-form-ec2-key.pub")

}

# custom VPC

resource "aws_vpc" "custom-vpc" {
    cidr_block = var.vpc_cidr_block

    enable_dns_support = true
    enable_dns_hostnames = true

    tags = {
      Name = "${var.env}-custom-VPC"
    }
  
}


# subnet 

resource "aws_subnet" "mySubnet" {
    count = var.instance_count

    vpc_id = aws_vpc.custom-vpc.id
    cidr_block = var.cidr_block[count.index]
    availability_zone = var.subnet_availability_zone[count.index]

    map_public_ip_on_launch = true

    tags = {
      Name = "${var.env}-Public-subnet${count.index + 1}"
    }
  
}



# Internet gateway (igw)

resource "aws_internet_gateway" "myInternetGateway" {

    vpc_id = aws_vpc.custom-vpc.id

    tags = {
      Name = "${var.env}-Internet-Gateway"
    }
  
}

# Route Table for subnets

resource "aws_route_table" "myRouteTable" {
    vpc_id = aws_vpc.custom-vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.myInternetGateway.id
    }

    tags = {
      Name = "${var.env}Public-Route-Table-for-subnet-1"
    }
  
}

# Associated Route table with the subnets

resource "aws_route_table_association" "association1" {
    count = var.instance_count

    subnet_id = aws_subnet.mySubnet[count.index].id
    route_table_id = aws_route_table.myRouteTable.id

}


# Security Groups

resource "aws_security_group" "my-Security-Group" {
    name = "${var.env}-automate-sg"
    description = "This will add a TF generated security group"
    vpc_id = aws_vpc.custom-vpc.id # ( interpolation)

    # inbound rules
    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        description = "TO allow ssh into the server "
        cidr_blocks = ["27.34.69.72/32"]
    }

    ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        description = "TO open the port for allowing HTTP communication."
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
      Name = "${var.env} - automate-sg"
    }
}
