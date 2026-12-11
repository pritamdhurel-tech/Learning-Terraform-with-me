# AWS Remote Terraform State Demonstration

This project demonstrates how Terraform can provision AWS infrastructure and store
its state in a remote Amazon S3 backend. It creates a custom VPC, public subnet,
internet gateway, route table, security group, EC2 key pair, two EC2 instances,
and an S3 bucket for Terraform state.

The project is an infrastructure learning example and should be treated as a
foundation for automation, not as production infrastructure. The configuration
shows the complete lifecycle of networking, compute, state management, and
repository conventions that a company can apply to real AWS environments.

## What this project teaches

- How to separate Terraform configuration from local state.
- How to configure an S3 remote backend with encryption and state locking.
- How to create a small AWS network without using the default VPC.
- How to create EC2 instances with a reusable key pair and subnet.
- How to derive public IP and DNS outputs from a `for_each` resource.
- How to use variables for environment and infrastructure defaults.
- How to identify and harden risks before promoting a sample to production.

## Architecture

```mermaid
flowchart TD
    User["Developer / Automation"] -->|terraform init, plan, apply| TF["Terraform CLI"]

    subgraph Bootstrap["Stage 1: Create infrastructure without an S3 backend"]
        TF -->|"No backend block: local state"| Local["Local state<br/>terraform.tfstate"]
        TF --> Config["Terraform configuration"]
        Config --> AWS
        Local -.->|"State recorded locally"| TF
    end

    subgraph AWS["Amazon Web Services - ap-south-1"]
        subgraph Network["Custom VPC: 10.0.0.0/16"]
            IGW["Internet Gateway<br/>Internet access"]
            RT["Public Route Table<br/>0.0.0.0/0 -> IGW"]
            Subnet["Public Subnet<br/>10.0.0.0/24<br/>ap-south-1a"]
            SG["Security Group automate-sg<br/>Inbound: TCP 22, 80, 8000<br/>Outbound: all IPv4 traffic"]
            Key["EC2 Key Pair<br/>remote-backup-ec2-key"]

            IGW --> RT
            RT -->|"Associates route for public traffic"| Subnet
            Subnet --> EC2Micro
            Subnet --> EC2Medium
            SG --> EC2Micro
            SG --> EC2Medium
            Key --> EC2Micro
            Key --> EC2Medium

            EC2Micro["EC2 Instance<br/>terraform-automate-micro-instance<br/>t2.micro"]
            EC2Medium["EC2 Instance<br/>terraform-automate-medium-instance<br/>t2.medium"]
        end

        Bucket["S3 Bucket<br/>my-common-state-remote-backups-54321<br/>force_destroy = true"]
    end

    Internet["Internet"] <-->|"HTTP 80, application 8000, SSH 22"| IGW
    TF -->|"First apply creates AWS resources and bucket"| AWS

    subgraph Migration["Stage 2: Configure and migrate to the remote backend"]
        TF -.->|"Terraform detects backend change"| Backend["S3 Backend Configuration<br/>terraform.tf"]
        Backend -->|"terraform init -migrate-state"| State["Remote State<br/>terraform.tfstate"]
        Local -->|"Copy existing state to S3"| State
        State -->|"Encrypted at rest"| Bucket
        State -->|"Native S3 lockfile with use_lockfile"| Lock["State Lock / Concurrency Protection"]
        TF <-->|"Read and write remote state"| State
    end

    subgraph Output["Terraform Outputs"]
        EC2IP["ec2_public_ip<br/>Public IP list"]
        EC2DNS["ec2_public_dns<br/>Public DNS list"]
    end

    EC2Micro --> EC2IP
    EC2Medium --> EC2IP
    EC2Micro --> EC2DNS
    EC2Medium --> EC2DNS

    classDef terra fill:#7B42BC,stroke:#4C2A85,color:#fff
    classDef aws fill:#FF9900,stroke:#A85F00,color:#111
    classDef network fill:#DCEEFF,stroke:#4472C4,color:#111
    classDef state fill:#E8F5E9,stroke:#388E3C,color:#111
    classDef compute fill:#FFF2CC,stroke:#BF9000,color:#111

    class TF,Config,Backend terra
    class AWS,Bucket,IGW,RT aws
    class Network,Subnet,SG,Key network
    class Local,State,Lock state
    class EC2Micro,EC2Medium compute
```

The VPC uses `10.0.0.0/16`, and the public subnet uses `10.0.0.0/24` in
`ap-south-1a`. The subnet automatically assigns public IP addresses. The security
group exposes SSH on port 22, HTTP on port 80, and application traffic on port 8000. All outbound IPv4 traffic is allowed.

The EC2 key pair is named `remote-backup-ec2-key`. Its public key is loaded from
`remote-backup-ec2-key.pub`. The matching private key must be stored securely and
must never be committed to source control.

## Resources

| Resource                                  | Purpose                                    |
| ----------------------------------------- | ------------------------------------------ |
| `aws_vpc.custom-vpc`                      | Isolated network for the EC2 instances     |
| `aws_subnet.mySubnet`                     | Public subnet in `ap-south-1a`             |
| `aws_internet_gateway.myInternetGateway`  | Internet access for the public subnet      |
| `aws_route_table.myRouteTable`            | Route for `0.0.0.0/0` traffic              |
| `aws_route_table_association.association` | Associates the subnet with the route table |
| `aws_security_group.my-Security-Group`    | Opens ports 22, 80, and 8000               |
| `aws_key_pair.deployer`                   | Registers the EC2 public key               |
| `aws_instance.myInstance`                 | Creates two EC2 instances with `for_each`  |
| `aws_s3_bucket.myBucket`                  | Stores the remote state bucket             |

## Remote state backend

The backend is configured in `terraform.tf`:

- Bucket: `my-common-state-remote-backups-54321`
- Key: `terraform.tfstate`
- Region: `ap-south-1`
- Encryption: enabled
- Locking: enabled with S3 native lockfile support

The lockfile mode requires a Terraform release that supports `use_lockfile`.
The bucket must already exist before Terraform initializes or runs an apply
against this backend.

> **Important bootstrap rule:** Terraform cannot configure an S3 backend until
> the bucket already exists. Do not add the `backend "s3"` block as the first
> step when creating the full infrastructure from scratch.

For a company implementation, the team should normally manage the state bucket
through a dedicated bootstrap or platform repository. Its lifecycle should be
protected, and it should not be removed by application infrastructure.

## Creating this project for the first time

Follow these stages for a fresh infrastructure deployment.

### 1. Deploy once without the S3 backend

Before the first deployment, temporarily remove or comment out the
`backend "s3"` block in `terraform.tf`, so the initial state is stored locally.
Keep the `aws_s3_bucket "myBucket"` resource in `s3.tf`.

Your initial `terraform.tf` should contain only the provider requirement:

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}
```

Then initialize and deploy normally:

```shell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

This first apply creates the infrastructure, including the S3 bucket
`my-common-state-remote-backups-54321`, while Terraform stores the state in the
local `terraform.tfstate` file.

### 2. Add the S3 backend

After the bucket has been created successfully, add the `backend "s3"` block back
to `terraform.tf`:

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }

  backend "s3" {
    bucket       = "my-common-state-remote-backups-54321"
    key          = "terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

Run initialization again so Terraform detects the backend change:

```shell
terraform init -migrate-state
```

Terraform asks whether to copy the existing local state to S3. Answer `yes` only
after reviewing the AWS profile, bucket name, region, and state key. Verify the
migration with:

```shell
terraform state list
terraform plan
```

From this point, Terraform reads and writes state through the S3 backend instead
of relying on the local state file. Keep `terraform.tfstate` and
`terraform.tfstate.backup` ignored and backed up according to the team recovery
policy.

## Prerequisites

- Terraform with support for `use_lockfile`
- AWS CLI
- An AWS account
- Permission to create VPC, EC2, IAM-independent key-pair, and S3 resources
- An AWS named profile called `terra-for-ec2-s3-vpc`
- The public key `remote-backup-ec2-key.pub`
- A separate private key stored outside the repository

Configure the AWS profile using:

```shell
aws configure --profile terra-for-ec2-s3-vpc
aws sts get-caller-identity --profile terra-for-ec2-s3-vpc
```

The provider and resources use `ap-south-1`. Verify that the profile has access
to create resources there and that the AMI ID is valid in that region.

## Recommended company approach

Use this project as a learning stage, then adopt the following lifecycle for a
real team.

1. **Bootstrap once**

   Create a versioned and encrypted S3 state bucket, a separate state account or
   access boundary, and least-privilege IAM roles. Enable bucket public-access
   blocks and deletion protection.

2. **Separate environments**

   Use separate state keys or state backends for development, staging, and
   production. Never share mutable infrastructure between environments through
   a single state file.

3. **Centralize identity**

   Replace the named local profile with CI/OIDC, AWS IAM Identity Center, or
   short-lived assumed roles. Do not store access keys in `.tfvars` files or
   source control.

4. **Use variables and validation**

   Add typed variables and validation for environment names, CIDR ranges, AMI
   IDs, instance types, volume types, and allowed AWS regions. Supply
   environment values through `-var-file` or a CI/CD system.

5. **Review every change**

   Run formatting, validation, plan generation, policy checks, peer review, and
   an approval gate before apply. Plan artifacts should be treated as
   environment-specific outputs.

6. **Control destructive actions**

   Avoid `force_destroy = true` on state or shared infrastructure buckets.
   Add lifecycle, change-control, and recovery procedures for state and data.

7. **Harden networking**

   Replace broad security-group CIDRs with approved corporate ranges or VPN
   access. Prefer private subnets and AWS Systems Manager for administration
   instead of public SSH.

8. **Protect the state**

   Restrict state access to infrastructure roles. Encrypt and version it, rotate
   credentials independently, and test disaster recovery. Treat state as
   sensitive because it can contain secrets and resource metadata.

## Running locally

Run all commands from this `remote-backup` directory.

```shell
terraform fmt -recursive
terraform init
terraform validate
terraform plan
terraform apply
```

Before `terraform init`, the remote S3 bucket must exist and your AWS profile
must have permission to read and write the bucket and lockfile.

After apply, use the project outputs:

```shell
terraform output
terraform output ec2_public_ip
terraform output ec2_public_dns
```

To SSH, use the matching private key and an output public IP:

```shell
ssh -i C:\path\to\private-key ubuntu@<public-ip>
```

Destroy only after confirming the environment and plan:

```shell
terraform plan -destroy
terraform destroy
```

## Migrating existing local state

If a local `terraform.tfstate` file already exists, back it up before changing
the backend.

```shell
Copy-Item terraform.tfstate terraform.tfstate.local-backup
terraform init -reconfigure
```

When migrating to the remote backend, follow this sequence instead:

```shell
terraform init -migrate-state
terraform state list
```

Do not keep both local state and remote state as sources of truth. Verify the
migrated state and remove local copies only after a successful backup and
approved recovery test.

## Outputs

| Output           | Description                                |
| ---------------- | ------------------------------------------ |
| `ec2_public_ip`  | Public IP addresses for both EC2 instances |
| `ec2_public_dns` | Public DNS names for both EC2 instances    |

## Variables

| Name                      | Default                 | Purpose                                             |
| ------------------------- | ----------------------- | --------------------------------------------------- |
| `ec2_ami_id`              | `ami-0cd977c8141478382` | AMI used to launch instances                        |
| `ec2_instance_type`       | `t2.micro`              | Unused in this resource's `for_each` configuration  |
| `ec2_default_volume_size` | `8`                     | Default root volume size in GiB                     |
| `ec2_volume_type`         | `gp3`                   | Root volume type                                    |
| `env`                     | `dev`                   | Environment value used in the volume-size condition |

There is no validation on the variables in this sample. In the EC2 resource,
`for_each` explicitly sets `t2.micro` and `t2.medium`; `ec2_instance_type` is
not used to select instance types.

## Security and cost considerations

- The public security group allows SSH, HTTP, and port 8000 from
  `0.0.0.0/0`. Restrict these rules for company use.
- The EC2 AMI ID is hard-coded and is valid only in the configured region.
  Prefer a dynamic Ubuntu AMI lookup or an approved company AMI.
- The `env` value defaults to `dev`, so the root volume currently uses
  `ec2_default_volume_size`. Change the production condition to match the
  validated environment naming convention.
- EC2 and S3 resources may incur AWS charges.
- `force_destroy = true` permits deletion of the bucket with objects. This is
  unsafe for remote state and should be removed for production.
- The current state and key files should not be committed. The existing
  `.gitignore` is directory-local and excludes state files and private keys.
- AWS profile names are workstation-specific. Do not expose or share credentials
  in Terraform variables or documentation.

## Common troubleshooting

| Problem                       | Likely resolution                                                           |
| ----------------------------- | --------------------------------------------------------------------------- |
| Backend bucket does not exist | Create the S3 bucket separately and confirm the region                      |
| Profile is unavailable        | Run `aws configure --profile terra-for-ec2-s3-vpc`                          |
| AMI not found                 | Verify `ec2_ami_id` in `ap-south-1` or use a data source                    |
| Key-pair conflict             | Import or remove the existing AWS key pair                                  |
| State lock remains held       | Confirm no apply or CI job is running, then investigate before unlocking    |
| CIDR or route conflict        | Verify that VPC ranges do not overlap or conflict with connected networks   |
| Permission denied             | Add only the AWS actions required for EC2, VPC, key-pair, and S3 operations |
