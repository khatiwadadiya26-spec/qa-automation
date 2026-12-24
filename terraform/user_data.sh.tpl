#!/bin/bash
set -e

apt-get update -y
apt-get install -y python3 python3-pip awscli

pip3 install requests pytest python-dotenv

mkdir -p /home/ubuntu/qa-tests
chown ubuntu:ubuntu /home/ubuntu/qa-tests

echo "REPORT_BUCKET=${bucket_name}" > /home/ubuntu/qa-tests/.env
chown ubuntu:ubuntu /home/ubuntu/qa-tests/.env

echo "QA test runner bootstrap complete." > /home/ubuntu/bootstrap_complete.log
