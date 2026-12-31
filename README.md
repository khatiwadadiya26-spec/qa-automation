# Secure Automated API Testing Pipeline!

## 1. Project Overview

An automated API testing pipeline for the Restful-Booker practice API, covering CRUD operations, authentication and negative security testing.

The project uses two independent test runners:

- **GitHub Actions:** Executes tests on pushes to `main`, every six hours and on manual triggers.
- **AWS EC2:** Runs the same test suite independently through a scheduled cron job.

Terraform manages the AWS infrastructure, while AWS services handle credentials, report storage, monitoring and failure notifications.

## 2. Architecture

| Component | Responsibility |
|---|---|
| Python + Pytest | API functional and security testing |
| GitHub Actions | Automated CI execution |
| EC2 | Independent scheduled test execution |
| Secrets Manager | Secure credential storage |
| S3 | Test report storage |
| IAM | Scoped AWS permissions |
| CloudWatch + SNS | Failure monitoring and email alerts |
| Terraform | Infrastructure provisioning |
| Security check script | Validation of deployed security settings |

Both runners execute the same test suite but operate independently and use separate credential sources.

GitHub Actions runs every six hours on the hour, while EC2 runs every six hours at the half-hour mark. This provides approximately three-hour intervals between scheduled checks.

## 3. Test Coverage

The Pytest suite covers:

| Area | Validation |
|---|---|
| Create | Booking creation and response validation |
| Read | Retrieval of existing bookings |
| Update | Successful authenticated updates |
| Delete | Successful deletion and resource removal |
| Authentication | Valid and invalid credentials |
| Authorization | Rejection of unauthorised requests |
| Negative testing | Invalid tokens, missing resources and incorrect credentials |

Tests follow the Arrange–Act–Assert pattern and use independent test data. Fixtures handle cleanup, and request timeouts prevent stalled executions.

**API-specific behaviour identified:**
- Successful DELETE requests return HTTP 201.
- Invalid login credentials return HTTP 200 with an error message in the response body.
- Unauthenticated requests return HTTP 403 rather than HTTP 401.

These behaviours are accounted for in the test assertions.

## 4. Repository Structure

| Directory / File | Purpose |
|---|---|
| `.github/workflows/api-tests.yml` | GitHub Actions workflow |
| `terraform/` | AWS infrastructure configuration |
| `tests/` | API tests, configuration and fixtures |
| `scripts/run_tests_ec2.sh` | EC2 test execution script |
| `scripts/security_check.py` | AWS security audit |
| `requirements.txt` | Python dependencies |
| `pytest.ini` | Pytest configuration |
| `README.md` | Project documentation |

The Terraform directory contains separate files for provider configuration, variables, IAM, networking, EC2, S3, secrets, monitoring and outputs.

## 5. Security Implementation

The project applies the following security controls:

- MFA enabled for AWS accounts.
- No hardcoded credentials in the test code.
- Credentials retrieved through GitHub Secrets or AWS Secrets Manager.
- EC2 permissions restricted to the resources required for execution.
- Temporary AWS credentials provided through an EC2 instance profile.
- SSH restricted to a single approved IP address.
- Public S3 access blocked.
- S3 and EBS encryption enabled.
- IMDSv2 enforced on EC2.
- GitHub Actions permissions restricted to read-only repository access.
- Automated validation of deployed security settings.

**Known limitation:** Terraform state contains secret values in plaintext, even when variables are marked sensitive. The state file is excluded from Git, but production deployments should use an encrypted remote backend with restricted access.

## 6. GitHub Actions Pipeline

Workflow: `.github/workflows/api-tests.yml`

**Execution triggers:**
- Push to `main`.
- Scheduled execution every six hours (`0 */6 * * *` UTC).
- Manual execution through `workflow_dispatch`.

During execution, the workflow retrieves credentials from GitHub Secrets, installs dependencies, runs Pytest and uploads a JUnit XML report.

Reports are retained as workflow artifacts, including when tests fail.

## 7. AWS Infrastructure Provisioning

Terraform provisions the EC2 runner, networking, IAM permissions, Secrets Manager, S3, CloudWatch and SNS resources.

Deployment commands:

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

The execution plan should be reviewed before applying changes.

The project uses `ap-south-1` (Mumbai) as its AWS region.

### Terraform Configuration

| File | Responsibility |
|---|---|
| `providers.tf` | AWS provider configuration, version and default tags |
| `variables.tf` | Configurable inputs and validation rules |
| `secrets.tf` | Secrets Manager resources |
| `s3.tf` | Private, encrypted report bucket and lifecycle rules |
| `network.tf` | Security group and network
