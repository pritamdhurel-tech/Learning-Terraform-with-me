# infra-app Terraform module

This module provisions one environment inside AWS. The root module calls it
three times for development, staging, and a production-style environment.

## Resources

- One VPC
- One or more public subnets
- One internet gateway
- One route table and route-table associations
- One security group
- An EC2 key pair
- One EC2 instance for each requested instance
- One S3 bucket with public access blocked
- Public IP and public DNS outputs for the EC2 instances

The EC2 user data installs Nginx and Docker on Ubuntu.

## Module inputs

| Name | Type | Description |
|---|---|---|
| `env` | `string` | Environment name. Valid values are `dev`, `stg`, and `prd`. |
| `ec2_ami_id` | `string` | AMI ID; must start with `ami-`. |
| `instance_count` | `number` | Number of EC2 instances and subnets to create. |
| `instance_type` | `string` | EC2 instance type. Validation allows the `t2` or `t3` family. |
| `ec2_volume_type` | `string` | Root EBS volume type. Valid values include `gp2`, `gp3`, `io1`, and `io2`. |
| `vpc_cidr_block` | `string` | CIDR block for the VPC. |
| `cidr_block` | `list(string)` | Subnet CIDRs. Its length must cover `instance_count`. |
| `subnet_availability_zone` | `list(string)` | Availability zones. Its length must cover `instance_count`. |

## Module outputs

| Name | Description |
|---|---|
| `ec2_instances_Public_Ips` | List of EC2 public IP addresses. |
| `ec2_instances_Public_DNS` | List of EC2 public DNS names. |

## Networking behavior

Subnets use `map_public_ip_on_launch = true`, and EC2 instances are assigned
public IP addresses explicitly. Every subnet is associated with the module's
route table, which has a `0.0.0.0/0` route through the internet gateway.

The security group permits:

- TCP port 22 from `0.0.0.0/0`
- TCP port 80 from `0.0.0.0/0`
- All outbound IPv4 traffic

## EC2 bootstrap

The combined EC2 user data runs:

1. `scripts/install_nginx.sh`
2. `scripts/install_docker.sh`

The scripts install Nginx and Docker CE on Ubuntu and enable both services.

## Storage and naming

The root EBS volume size is currently 8 GiB for every valid environment. The
module contains a conditional for a 20 GiB volume when `env == "prod"`, but
`prod` is not an accepted environment value and `prd` is used by the root
configuration.

The S3 bucket name is:

```text
${env}-bucket-infra-app-021
```

Public ACLs, public bucket policies, public ACL inheritance, and public bucket
access are blocked by the module's public-access-block resource.
