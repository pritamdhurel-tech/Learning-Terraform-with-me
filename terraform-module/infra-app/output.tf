output "ec2_instances_Public_Ips" {
    value = aws_instance.myInstance[*].public_ip
    description = "This helps to print instances public ips"
  
}

output "ec2_instances_Public_DNS" {
    value = aws_instance.myInstance[*].public_dns
    description = "This helps to print instances public dns"
  
}