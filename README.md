# Project 9: The One-Click Data Center

A complete, working environment — networking, compute, database, storage, and monitoring — provisioned from a **single CloudFormation template and a single command**. This is the same "Quick Start" pattern AWS itself uses for reference architectures you can launch with one click from the Console.

![Architecture Diagram](diagrams/architecture.svg)

---

## Table of Contents
- [Overview](#overview)
- [Problem Statement](#problem-statement)
- [What Gets Created](#what-gets-created)
- [Architecture](#architecture)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Step-by-Step Deployment Guide](#step-by-step-deployment-guide)
- [Launching via the Console (True "One-Click")](#launching-via-the-console-true-one-click)
- [Testing the Environment](#testing-the-environment)
- [Security Design](#security-design)
- [What You'll Learn](#what-youll-learn)
- [Possible Extensions](#possible-extensions)
- [Cleanup](#cleanup)
- [License](#license)

---

## Overview

Sometimes you don't want a highly modular, multi-file infrastructure project — you want a **complete, working environment right now**, from a single file, with a single command. This project is exactly that: one CloudFormation template that provisions a full VPC (public + private subnets across 2 AZs), a web-tier EC2 instance, a private RDS MySQL database, an encrypted S3 bucket, and a CloudWatch dashboard — all created together, all torn down together.

## Problem Statement

Highly modular infrastructure (like the [Automated Infrastructure Factory](https://github.com/Maarioon/automated-infrastructure-factory) project in this profile) is right for ongoing, multi-environment operations — but it's overkill for a demo environment, a proof of concept, or a "give me a working sandbox in the next five minutes" situation. This project demonstrates the opposite end of that spectrum: everything in one file, optimized for launch speed and simplicity over long-term modularity.

## What Gets Created

- A VPC with 1 public subnet and 2 private subnets (across 2 Availability Zones)
- An Internet Gateway and public route table
- An EC2 instance in the public subnet, running Apache, reachable over HTTP
- An RDS MySQL instance in the private subnets, reachable only from the web tier's security group
- An encrypted, fully private S3 bucket
- A CloudWatch dashboard showing EC2 and RDS CPU utilization

## Architecture

```
create-stack (1 template) → VPC
                              ├── Public Subnet → EC2 (web)
                              ├── Private Subnets (2 AZ) → RDS MySQL
                              ├── S3 Bucket (encrypted, private)
                              └── CloudWatch Dashboard
```

See [`diagrams/architecture.svg`](diagrams/architecture.svg) for the visual version.

## Repository Structure

```
.
├── README.md
├── infrastructure/
│   ├── one-click-template.yaml     # The entire environment, one file
│   └── deploy.sh                   # CLI launcher
└── diagrams/
    └── architecture.svg
```

## Prerequisites

- An AWS account with permissions to create VPC, EC2, RDS, S3, and CloudWatch resources
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), configured

## Step-by-Step Deployment Guide

1. Clone the repo:
   ```bash
   git clone https://github.com/Maarioon/one-click-data-center.git
   cd one-click-data-center
   ```
2. Run the launcher:
   ```bash
   chmod +x infrastructure/deploy.sh
   ./infrastructure/deploy.sh
   ```
3. You'll be prompted for a database username and password (never hardcoded in the template — passed as `NoEcho` parameters). The script then creates the stack and waits for completion.
4. Once complete, it prints the web URL, database endpoint, S3 bucket name, and a direct link to the CloudWatch dashboard.

## Launching via the Console (True "One-Click")

For an actual one-click experience matching AWS's own Quick Start pattern: upload `infrastructure/one-click-template.yaml` to an S3 bucket, then build a Console URL in this form:
```
https://console.aws.amazon.com/cloudformation/home?region=us-east-1#/stacks/quickcreate?templateURL=YOUR_S3_TEMPLATE_URL&stackName=one-click-data-center
```
Anyone with this link can launch the full stack by clicking "Create Stack" once, with only the DB username/password to fill in — no CLI required.

## Testing the Environment

1. Visit the `WebURL` output in a browser — you should see "One-Click Data Center is live."
2. Confirm the `DatabaseEndpoint` output resolves, but note it is **not** reachable from your local machine directly (it's in a private subnet) — this is by design; connect to it from the EC2 instance via SSH if you want to test the connection directly.
3. Check the CloudWatch dashboard link — you should see live CPU metrics for both the EC2 instance and the RDS database.

## Security Design

- The RDS instance's security group only allows inbound MySQL traffic from the web tier's security group — not from any CIDR range.
- The RDS instance is **not** publicly accessible (`PubliclyAccessible: false`), even though it sits in the same VPC as a public-facing web server.
- The S3 bucket blocks all forms of public access (`BlockPublicAcls`, `BlockPublicPolicy`, `IgnorePublicAcls`, `RestrictPublicBuckets` all `true`) and is encrypted at rest by default.
- Database credentials are passed as CloudFormation parameters marked `NoEcho: true`, so they never appear in plaintext in the CloudFormation Console's event history.
- The database uses `DeletionPolicy: Snapshot`, so deleting the stack takes a final snapshot rather than silently destroying data.

## What You'll Learn

- Structuring a complete, self-contained CloudFormation template (as opposed to modular nested stacks — see the companion [Modular Multi-Tier Network](https://github.com/Maarioon/modular-multi-tier-network) project for that contrast)
- Using `AWS::SSM::Parameter::Value` to always resolve the latest Amazon Linux AMI automatically, rather than hardcoding an AMI ID that goes stale
- Passing sensitive parameters safely with `NoEcho`
- Building a CloudFormation quick-create Console URL for true one-click deployment
- Embedding a CloudWatch dashboard definition directly in the same template as the resources it monitors

## Possible Extensions

- Add an **Application Load Balancer** and Auto Scaling Group instead of a single EC2 instance
- Add **Systems Manager Session Manager** access instead of exposing port 22 to the internet
- Convert the single template into **nested stacks** and compare directly against the Modular Multi-Tier Network project
- Add **AWS Backup** for automated, scheduled RDS/EBS backups beyond the deletion-time snapshot

## Cleanup

```bash
aws cloudformation delete-stack --stack-name one-click-data-center --region us-east-1
aws cloudformation wait stack-delete-complete --stack-name one-click-data-center --region us-east-1
```
Note: because of `DeletionPolicy: Snapshot` on the database, a final RDS snapshot will remain after stack deletion — delete it manually via the RDS Console if you don't need it.

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
