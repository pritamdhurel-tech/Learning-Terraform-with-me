# Ec2 instance

resource "aws_instance" "myInstance" {
    ami = var.ec2_ami_id

    count = var.instance_count

    instance_type = var.instance_type

    user_data = <<-EOF
    ${file("${path.module}/scripts/install_nginx.sh")}
    ${file("${path.module}/scripts/install_docker.sh")}

    EOF

    key_name = aws_key_pair.deployer.id

    subnet_id = aws_subnet.mySubnet[count.index].id

    vpc_security_group_ids = [aws_security_group.my-Security-Group.id]

    associate_public_ip_address = true

    depends_on = [ aws_security_group.my-Security-Group , aws_key_pair.deployer ]


    # storage
    root_block_device {
      volume_size = var.env == "prod" ? 20 : 8
      volume_type = var.ec2_volume_type
    }

    tags = {
        # Name = "terraform-instance"
        Name = "${var.env} - instance - ${count.index + 1}"
    }

}