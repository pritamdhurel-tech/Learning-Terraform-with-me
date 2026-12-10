# Terraform AWS Infrastructure Module

This project uses a reusable Terraform module to create separate development,
staging, and production-style AWS environments. Each environment has its own
VPC, subnets, internet gateway, route table, security group, EC2 instances,
and private S3 bucket.

The root module discovers the most recent available Ubuntu AMI and passes
environment-specific settings to three instances of `infra-app`.

## Architecture

```mermaid
flowchart TB
    Root["Root Terraform configuration<br/>main.tf"]
    Ami["Latest matching Ubuntu AMI<br/>AWS ap-south-1"]
    Root -->|passes environment-specific inputs| Dev
    Root -->|passes environment-specific inputs| Stg
    Root -->|passes environment-specific inputs| Prd
    Ami --> Dev
    Ami --> Stg
    Ami --> Prd

    subgraph Dev["Development module instance"]
        DVPC["Custom VPC<br/>10.0.0.0/16"]
        DSub["Public subnet<br/>10.0.1.0/24"]
        DIGW["Internet Gateway"]
        DRT["Route table<br/>0.0.0.0/0 to IGW"]
        DEC2["1 × t2.micro EC2<br/>Nginx + Docker"]
        DS3["Private S3 bucket"]
        DVPC --> DSub
        DVPC --> DIGW
        DSub --- DRT
        DRT --> DIGW
        DVPC --> DEC2
        DVPC --> DS3
    end

    subgraph Stg["Staging module instance"]
        SVPC["Custom VPC<br/>10.0.0.0/16"]
        SSub["Public subnet<br/>10.0.1.0/24"]
        SIGW["Internet Gateway"]
        SRT["Route table<br/>0.0.0.0/0 to IGW"]
        SEC2["1 × t2.nano EC2<br/>Nginx + Docker"]
        SS3["Private S3 bucket"]
        SVPC --> SSub
        SVPC --> SIGW
        SSub --- SRT
        SRT --> SIGW
        SVPC --> SEC2
        SVPC --> SS3
    end

    subgraph Prd["Production-style module instance"]
        PVPC["Custom VPC<br/>172.0.0.0/16"]
        PSub1["Public subnet 1<br/>172.0.1.0/24"]
        PSub2["Public subnet 2<br/>172.0.2.0/24"]
        PIGW["Internet Gateway"]
        PRT["Route table<br/>0.0.0.0/0 to IGW"]
        PEC2["2 × t2.medium EC2<br/>Nginx + Docker"]
        PS3["Private S3 bucket"]
        PVPC --> PSub1
        PVPC --> PSub2
        PVPC --> PIGW
        PSub1 --- PRT
        PSub2 --- PRT
        PRT --> PIGW
        PVPC --> PEC2
        PVPC --> PS3
    end
```

EC2 instances are placed in subnets based on their list index. The first
instance uses subnet 1 and the second production-style instance uses subnet 2.

## Environment configuration

| Environment | Module label | VPC CIDR | Subnet CIDRs | EC2 instances | Instance type | Root volume |
|---|---|---|---|---:|---|---:|
| Development | `dev-app` | `10.0.0.0/16` | `10.0.1.0/24` | 1 | `t2.micro` | 8 GiB `gp3` |
| Staging | `stg-app` | `10.0.0.0/16` | `10.0.1.0/24` | 1 | `t2.nano` | 8 GiB `gp3` |
| Production-style | `prd-app` | `172.0.0.0/16` | `172.0.1.0/24`, `172.0.2.0/24` | 2 | `t2.medium` | 8 GiB `gp3` |

All environments use Ubuntu AMIs discovered dynamically in `ap-south-1`.
Development and staging run in Availability Zone `ap-south-1a`; the
production-style environment uses `ap-south-1a` and `ap-south-1b`.

## What this project demonstrates

- Reusable Terraform modules with environment-specific inputs.
- AWS VPC, subnet, internet gateway, route table, security group, EC2, key pair,
  and S3 resource configuration.
- EC2 bootstrap with Nginx and Docker installation scripts.
- Input validation for environment names, CIDRs, AMI IDs, instance families,
  and EBS volume types.
- Terraform outputs for EC2 public IP addresses and DNS names.
- Private bucket access via S3 public-access-block settings.

## Repository layout

```text
terraform-module/
├── main.tf                    # AMI lookup and environment module instances
├── providers.tf               # AWS provider region and profile
├── terraform.tf               # AWS provider requirement
├── README.md
├── infra-app/
│   ├── ec2.tf                 # EC2 instances and bootstrap
│   ├── output.tf              # Instance IP and DNS outputs
│   ├── s3.tf                  # S3 bucket and public-access block
│   ├── variable.tf            # Module inputs and validation
│   ├── vpc.tf                 # VPC, networking, key pair, security group
│   └── scripts/
│       ├── install_docker.sh
│       └── install_nginx.sh
└── .gitignore
```

## Requirements

- Terraform installed locally.
- An AWS account with permissions to create the resources in this project.
- AWS CLI credentials for profile `terra-for-ec2-s3-vpc`, or an updated
  `providers.tf`.
- EC2 public key `terra-form-ec2-key.pub` in the project root.
- Matching private key kept locally and never committed.

The provider is configured for `ap-south-1`. Change the provider region and
Availability Zone inputs together if deploying in another region.

## Run it

Run these commands from this directory:

```shell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

After applying, Terraform prints the public IP and DNS outputs for each
environment. Destroy the resources with:

```shell
terraform destroy
```

Review the plan before applying. AWS resources may incur charges. S3 bucket
names must be globally unique; the names are:

| Environment | Bucket name |
|---|---|
| Development | `dev-bucket-infra-app-021` |
| Staging | `stg-bucket-infra-app-021` |
| Production-style | `prd-bucket-infra-app-021` |

## Outputs

| Output | Source |
|---|---|
| `dev_infra_app_public_ips` | Development EC2 public IP list |
| `dev_infra_app_public_dns` | Development EC2 public DNS list |
| `stg_infra_app_public_ips` | Staging EC2 public IP list |
| `stg_infra_app_public_dns` | Staging EC2 public DNS list |
| `prd_infra_app_public_ips` | Production-style EC2 public IP list |
| `prd_infra_app_public_dns` | Production-style EC2 public DNS list |

## Security and production considerations

- The security group allows SSH (`TCP/22`) and HTTP (`TCP/80`) from
  `0.0.0.0/0`. Restrict SSH and, if required, HTTP to trusted source ranges.
- All subnets are associated with the module's route table, and that table
  sends `0.0.0.0/0` traffic to the internet gateway.
- Development and staging use separate VPCs with the same CIDR block. Do not
  connect or peer these VPCs until their address ranges are changed.
- `172.0.0.0/16` is a public IP address range, not a private RFC 1918 range.
  Use a private range such as `172.16.0.0/16` for production networking.
- The EC2 root-volume expression checks `var.env == "prod"`, but valid
  environment values are `dev`, `stg`, and `prd`. Every environment therefore
  currently receives an 8 GiB root volume.
- The AWS profile is hard-coded in `providers.tf`. Team and CI deployments
  should supply credentials through environment variables or an external AWS
  profile.
- Consider per-environment Terraform state, remote state with locking, and
  consistent S3 bucket naming for production use.
