# Terraform Explained: From Zero to Writing Your Own Files

## Part 1: The Big Idea Before Any Code

Terraform works on ONE core principle: **you describe the END STATE you want, not the steps to get there.**

Compare these two approaches to getting a pizza:

**Imperative (manual/AWS console clicking):**
"Open the oven. Preheat to 450°F. Wait 10 min. Put pizza in. Wait 12 min. Take out."

**Declarative (Terraform):**
"I want a cooked pizza." — and the oven figures out *how* to get there.

In AWS terms:
- **Manual way:** Click "Launch Instance" → pick AMI → pick instance type → configure security group → click through 8 screens → launch.
- **Terraform way:** Write "I want 1 EC2 instance, this size, this AMI, this security group" in a text file → run one command → Terraform figures out the API calls to AWS to make that true.

**This is why Terraform files describe WHAT, not HOW.** Keep this in your head for everything below.

---

## Part 2: The File Types You'll See (and Why They're Split Up)

In the project, you saw multiple files: `providers.tf`, `variables.tf`, `main.tf`, `outputs.tf`. Here's why we don't just dump everything in one file:

| File | Purpose | Plain English |
|---|---|---|
| `providers.tf` | Which cloud, which region | "I'm building in AWS, here's which region" |
| `variables.tf` | Inputs/settings that can change | "Here are the knobs you can adjust without touching the actual resource code" |
| `main.tf` | The actual resources being created | "Here's the EC2 instance, security group, etc." |
| `outputs.tf` | Information to show you after creation | "After I build this, tell me the IP address" |

**Important:** Terraform doesn't actually care about file names or how many files you use — it reads EVERY `.tf` file in a folder and treats them as one combined set of instructions. Splitting into these files is purely a human convention for organization, not a technical requirement. You could put everything in one giant file called `whatever.tf` and it would work identically.

---

## Part 3: `providers.tf` — Explained Line by Line

```hcl
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

- `terraform { }` block — this is metadata ABOUT Terraform itself, not about your infrastructure.
- `required_version = ">= 1.5.0"` — "This file needs Terraform version 1.5.0 or newer to run correctly." Protects against someone using an old Terraform version and getting confusing errors.
- `required_providers { }` — "I need a plugin to talk to AWS specifically." Terraform itself knows nothing about AWS — it needs a **provider plugin** (like a translator) to know how to create EC2 instances, S3 buckets, etc.
- `source = "hashicorp/aws"` — where to download that AWS plugin from (HashiCorp's official registry).
- `version = "~> 5.0"` — "use any version starting with 5.x, but not 6.0 or above." The `~>` means "compatible with this major version."

```hcl
provider "aws" {
  region = var.aws_region
}
```

- This actually CONFIGURES the AWS plugin — telling it which region to operate in.
- `var.aws_region` — this is reading a **variable** (defined elsewhere, in `variables.tf`) instead of hardcoding the region directly. We'll explain `var.` fully in Part 4.

**If you wrote this yourself from scratch, the absolute minimum version would be:**
```hcl
provider "aws" {
  region = "us-east-1"
}
```
Everything else (version pinning, variables) is best practice layered on top — but this 3-line version alone is technically enough to start.

---

## Part 4: `variables.tf` — Explained Line by Line

```hcl
variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}
```

Think of a `variable` block as **defining a labeled input box** that other parts of your Terraform files can fill in or read from.

- `variable "aws_region"` — the name you'll use to refer to this later (`var.aws_region`)
- `description` — just a human-readable note, purely for documentation, doesn't affect behavior
- `type = string` — Terraform enforces this must be text, not a number or list — catches mistakes early
- `default = "us-east-1"` — if nobody specifies a value, use this automatically

**Why use variables instead of just hardcoding values everywhere?**

Imagine you hardcoded `"us-east-1"` directly in 5 different places in your files. Now you want to switch to `"us-west-2"`. You'd have to find and change it in all 5 places, and risk missing one.

With a variable, you define `"us-east-1"` ONCE here, reference it as `var.aws_region` everywhere else, and changing it in ONE place updates everything.

```hcl
variable "key_pair_name" {
  description = "Name of an existing EC2 key pair for SSH access"
  type        = string
}
```

Notice: **no `default` here.** This means Terraform will **force you to provide a value** before it'll run — because there's no sensible universal default for "which SSH key pair do you own." This is intentional: some things (like region) have reasonable defaults, other things (like your specific key pair name) genuinely must come from you.

**How do you actually provide a value for a variable with no default?** Three ways:
1. A `terraform.tfvars` file (what you saw in the project — a simple file with `key_pair_name = "my-actual-key"`)
2. Command line: `terraform apply -var="key_pair_name=my-actual-key"`
3. Environment variable: `TF_VAR_key_pair_name=my-actual-key`

**If you wrote your own simple variable file, the minimum pattern is just:**
```hcl
variable "instance_type" {
  default = "t2.micro"
}
```
Even `description` and `type` are optional — they're good practice, not required.

---

## Part 5: `main.tf` — The Actual Resources (the heart of it)

### 5a. The Resource Block Pattern (THE most important pattern to memorize)

Every single resource in Terraform follows this exact shape:

```hcl
resource "PROVIDER_RESOURCE_TYPE" "YOUR_LOCAL_NAME" {
  setting_1 = value
  setting_2 = value
}
```

Breaking down:
- `resource` — the keyword, always the same, means "I want Terraform to create/manage this thing"
- `"PROVIDER_RESOURCE_TYPE"` — a fixed string defined by the AWS provider plugin, telling Terraform WHAT kind of thing this is (e.g., `"aws_instance"` = an EC2 instance, `"aws_s3_bucket"` = an S3 bucket). You don't invent these — you look them up in the Terraform AWS provider documentation.
- `"YOUR_LOCAL_NAME"` — a name YOU choose, used only within this Terraform project to refer back to this specific resource later (e.g., in outputs, or when one resource needs to reference another)
- The `{ }` body — the actual configuration/settings for that resource

### 5b. The `data` block — a special, different concept

```hcl
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}
```

**Crucial distinction:** `resource` blocks CREATE something new. `data` blocks READ/LOOK UP something that already exists (but you don't manage it with Terraform).

Here, we're not creating an Ubuntu image — Canonical (Ubuntu's maker) already published it on AWS. We're just asking AWS: "find me the latest Ubuntu 22.04 image ID, I don't want to hardcode an ID that might become outdated."

- `most_recent = true` — if multiple matches, give me the newest one
- `owners = ["099720109477"]` — this specific numeric ID belongs to Canonical on AWS — restricts the search to only their official images (security — stops you accidentally using a random stranger's fake "Ubuntu" image)
- `filter { }` — narrows the search by name pattern (the `*` is a wildcard)

**You reference this later as:** `data.aws_ami.ubuntu.id` — notice it starts with `data.` instead of just the resource name, because it's a data lookup, not a resource creation.

### 5c. The Security Group resource, piece by piece

```hcl
resource "aws_security_group" "qa_runner_sg" {
  name_prefix = "${var.project_name}-sg-"
  description = "Allow SSH access for QA test runner"
```

- `name_prefix` instead of `name` — Terraform will append random characters to avoid naming collisions if you create/destroy this repeatedly. Using plain `name` would fail the second time you tried to recreate it if the old one wasn't fully deleted yet.
- `"${var.project_name}-sg-"` — this is **string interpolation**. The `${ }` syntax lets you embed a variable's value INSIDE a text string. If `var.project_name` = `"qa-automation"`, this becomes `"qa-automation-sg-"`.

```hcl
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }
```

- `ingress` = **incoming** traffic rules (what's allowed to come INTO this resource)
- `from_port = 22`, `to_port = 22` — port 22 is the standard SSH port. Setting from=to=22 means "only this exact port," not a range.
- `protocol = "tcp"` — SSH uses TCP (as opposed to UDP)
- `cidr_blocks = [var.allowed_ssh_cidr]` — a LIST (square brackets = list in Terraform) of IP ranges allowed in. CIDR notation like `"0.0.0.0/0"` means "any IP address in the world" — fine for learning, dangerous for real production (should be locked to your specific IP).

```hcl
  egress {
    description = "Allow all outbound (API calls to test target)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
```

- `egress` = **outgoing** traffic (what this resource is allowed to send OUT)
- `from_port = 0, to_port = 0, protocol = "-1"` — this specific combination is AWS's way of saying "all ports, all protocols" — i.e., no restrictions on outbound traffic. Makes sense: your test script needs to be able to call ANY external API (your real application's API), so you can't lock this down to one specific port in advance.

### 5d. The S3 Bucket (much simpler resource)

```hcl
resource "aws_s3_bucket" "test_reports" {
  bucket_prefix = "${var.project_name}-reports-"
  tags = {
    Name    = "${var.project_name}-reports"
    Purpose = "qa-test-runner"
  }
}
```

- `bucket_prefix` (not `bucket`) — same reasoning as `name_prefix` earlier: avoids naming collisions since S3 bucket names must be globally unique across ALL of AWS (not just your account!).
- `tags = { }` — this is a **map** (curly braces = key-value pairs in Terraform, as opposed to square brackets = list). Tags are just labels you attach to AWS resources for organization/billing purposes — they don't affect functionality at all, purely for humans to identify things later in the AWS console.

### 5e. The IAM Role + Policy (the trickiest part — permissions)

This is genuinely the most confusing part for beginners, so let's slow down here specifically.

```hcl
resource "aws_iam_role" "qa_runner_role" {
  name_prefix = "${var.project_name}-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}
```

**Plain English explanation:** This creates an **identity/role** — think of it like creating a special ID badge. The `assume_role_policy` part specifically answers: "WHO is allowed to WEAR this badge?" Here, the answer is `ec2.amazonaws.com` — meaning: EC2 instances specifically are allowed to use this badge. A Lambda function or a different AWS service couldn't use this same badge.

- `jsonencode({...})` — Terraform lets you write what LOOKS like a Terraform map, but `jsonencode()` converts it into an actual JSON text string, because AWS's IAM system specifically requires policies in JSON format internally. This is a common pattern you'll see — don't worry about memorizing JSON syntax separately, just know `jsonencode()` exists for exactly this situation.

```hcl
resource "aws_iam_role_policy" "qa_runner_s3_policy" {
  name_prefix = "${var.project_name}-s3-policy-"
  role        = aws_iam_role.qa_runner_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:PutObject",
        "s3:GetObject",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.test_reports.arn,
        "${aws_s3_bucket.test_reports.arn}/*"
      ]
    }]
  })
}
```

This is a DIFFERENT, second concept: now that we have the "badge" (role), what is this badge actually ALLOWED TO DO? This is the **permissions** attached to that badge.

- `role = aws_iam_role.qa_runner_role.id` — THIS IS CRUCIAL TO UNDERSTAND: this is Terraform **referencing one resource from another**. We're saying "attach this policy to THAT role we created above." This is how resources link together — by referencing `resource_type.local_name.attribute`.
- `Action = ["s3:PutObject", "s3:GetObject", "s3:ListBucket"]` — the specific permissions granted: write files, read files, list what's in the bucket. Notice what's NOT here: no `s3:DeleteObject` — meaning this role genuinely cannot delete anything, even if compromised. This is called "least privilege" — only grant exactly what's needed, nothing more.
- `Resource = [aws_s3_bucket.test_reports.arn, "${aws_s3_bucket.test_reports.arn}/*"]` — again, referencing the bucket we created earlier by its "ARN" (Amazon Resource Name — a unique ID AWS gives every resource). The two entries mean: permission on the bucket itself, AND on everything inside it (`/*`).

```hcl
resource "aws_iam_instance_profile" "qa_runner_profile" {
  name_prefix = "${var.project_name}-profile-"
  role        = aws_iam_role.qa_runner_role.name
}
```

**Why does this exist, when we already made the role?** This is an AWS-specific quirk: EC2 instances can't wear an IAM "role" badge directly — they need an "instance profile" as a special wrapper/container around the role, specifically for attaching to EC2. Just remember: **if you want an EC2 instance to have permissions, you need: role → policy → instance profile → attached to the instance.** Four pieces, always in that order.

### 5f. The EC2 Instance itself (where everything comes together)

```hcl
resource "aws_instance" "qa_test_runner" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.qa_runner_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.qa_runner_profile.name
```

Look closely — **every single line here references something we built earlier**:
- `ami = data.aws_ami.ubuntu.id` → the Ubuntu image we looked up
- `instance_type = var.instance_type` → the variable (defaults to `t2.micro`)
- `key_name = var.key_pair_name` → the variable you must provide
- `vpc_security_group_ids = [aws_security_group.qa_runner_sg.id]` → the security group we built (note: this expects a LIST, hence square brackets, even though we only have one)
- `iam_instance_profile = aws_iam_instance_profile.qa_runner_profile.name` → the permissions wrapper we built

**This is the entire point of Terraform's power: resources reference each other, and Terraform automatically figures out the correct ORDER to create things in** (it knows it must create the security group BEFORE the EC2 instance that uses it, without you telling it explicitly).

```hcl
  user_data = templatefile("${path.module}/user_data.sh.tpl", {
    bucket_name = aws_s3_bucket.test_reports.bucket
  })
```

- `user_data` — a special EC2 feature: a script that runs AUTOMATICALLY the first time the instance boots up, with zero manual intervention.
- `templatefile(...)` — reads an external file (`user_data.sh.tpl`) and lets you inject variables into it (here, passing in the actual bucket name so the script knows which bucket to use).
- `${path.module}` — a built-in Terraform variable meaning "the folder this Terraform file is in" — ensures the file path works regardless of where you run Terraform from.

---

## Part 6: `outputs.tf` — Explained

```hcl
output "instance_public_ip" {
  description = "Public IP of the QA test runner instance"
  value       = aws_instance.qa_test_runner.public_ip
}
```

- `output` blocks don't CREATE anything — they just **display information** after Terraform finishes, printed to your terminal.
- `value = aws_instance.qa_test_runner.public_ip` — reading an attribute (`public_ip`) off the instance we created. AWS assigns this automatically; we didn't set it ourselves, we're just asking Terraform to tell us what AWS decided.

**Why bother with outputs?** Without this, after running `terraform apply`, you'd have no easy way to know the IP address to SSH into — you'd have to go dig through the AWS console manually. Outputs save you that step.

---

## Part 7: The `user_data.sh.tpl` file — just a bash script

```bash
#!/bin/bash
set -e

apt-get update -y
apt-get install -y python3 python3-pip awscli
pip3 install requests pytest python-dotenv

mkdir -p /home/ubuntu/qa-tests
chown ubuntu:ubuntu /home/ubuntu/qa-tests

echo "REPORT_BUCKET=${bucket_name}" > /home/ubuntu/qa-tests/.env
chown ubuntu:ubuntu /home/ubuntu/qa-tests/.env
```

This isn't really Terraform syntax at all — it's a normal Linux bash script, just triggered BY Terraform/EC2 automatically on first boot.

- `#!/bin/bash` — tells Linux "run this file using bash"
- `set -e` — "if any single command fails, stop immediately" (prevents silently continuing after an error)
- `apt-get update/install` — standard Ubuntu package installation
- `${bucket_name}` — this ONE line is special: because this file was loaded via `templatefile()` in Terraform, Terraform substitutes this placeholder with the real bucket name before the script ever runs on the EC2 instance.

---

## Part 8: The Actual Commands You Run

```bash
terraform init      # downloads the AWS provider plugin (run once per project)
terraform plan       # shows you WHAT WOULD happen, without doing it (dry run)
terraform apply      # actually creates everything (asks for confirmation first)
terraform destroy    # deletes everything it created (cleanup)
```

**Always run `plan` before `apply`** — it's your safety check, showing exactly what will be created/changed/destroyed before committing to it.

---

## Part 9: How to Write YOUR OWN Simple File From Scratch

Here's the minimum skeleton for literally any new resource, which you can now reuse as a mental template:

```hcl
# 1. Tell Terraform which provider
provider "aws" {
  region = "us-east-1"
}

# 2. Define any resource using the pattern:
resource "aws_SOMETHING" "my_name" {
  setting_1 = "value"
  setting_2 = "value"
}

# 3. (optional) show info after creation
output "something_useful" {
  value = aws_SOMETHING.my_name.some_attribute
}
```

To find what `SOMETHING` and `setting_1`/`setting_2` should be for any AWS resource, search: **"terraform aws [resource name] documentation"** — e.g., "terraform aws s3 bucket documentation." The official Terraform Registry page for every resource type lists every possible setting, with examples.

---

## Part 10: Self-Test — Can You Explain These?

Before moving on, make sure you can explain in your own words:
1. Why `data` blocks are different from `resource` blocks
2. Why the security group had to be created before the EC2 instance could reference it
3. What `${var.project_name}` actually does
4. Why `vpc_security_group_ids` needed square brackets `[ ]` but `tags` needed curly braces `{ }`
5. What `terraform plan` does differently from `terraform apply`

If you can answer all 5 without looking back, you genuinely understand the core mechanics — the rest is just learning more resource types as you need them, using the same patterns.
