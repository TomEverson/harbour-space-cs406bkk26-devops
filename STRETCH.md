# Stretch: provision with Terraform

`terraform/` declares everything the pipeline deploys to:

- `aws_key_pair` — public half of `~/.ssh/cs406-ec2`. The private half lives only
  on my laptop and in Jenkins Credentials (`ec2-ssh`, user `ubuntu`).
- `aws_security_group` — tcp/4444 from anywhere, tcp/22 from `var.ssh_cidrs`,
  allow-all egress.
- `aws_instance` — `t2.micro`, Ubuntu 24.04 LTS, default VPC, IMDSv2 only,
  encrypted 8 GB gp3 root volume.

Every resource also gets `Cohort=CS406BKK-2026` and `Owner=Tom Everson` through
the provider's `default_tags`.

```bash
terraform -chdir=terraform init
terraform -chdir=terraform apply
terraform -chdir=terraform output -raw public_ip   # -> Jenkins EC2_HOST parameter
terraform -chdir=terraform destroy                 # when done, to stop paying
```

## What the plan caught that the console would not

The AMI comes from a `most_recent = true` lookup, and the plan marks a changed
`ami` as `# forces replacement`. So once Canonical publishes a newer Ubuntu image,
a routine `apply` would destroy the server and give it a new public IP, breaking
the Jenkins target. In the console you pick an AMI once and
never see this. I added `lifecycle { ignore_changes = [ami] }` so the instance is
only replaced when I choose to.

## What was more annoying than the console

Finding the image. The console's launch wizard offers "Ubuntu 24.04" in a
dropdown; in Terraform I had to look up Canonical's owner account ID
(`099720109477`) and the exact image name pattern
(`ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*`). Also, a Terraform
security group drops the default allow-all egress rule, so it has to be written
out by hand, or `apt` and anything else outbound silently stops working.
