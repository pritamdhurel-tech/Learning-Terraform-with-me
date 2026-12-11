
# output for for each
output "ec2_public_ip" {
    value = [
        for instance in aws_instance.myInstance : instance.public_ip
    ]
  
}


output "ec2_public_dns" {
    value = [
        for instance in aws_instance.myInstance : instance.public_dns
    ]
  
}