#!/bin/bash
# ------------------------------------------------------------------
# Launches the entire "One-Click Data Center" environment with a
# single command. This is the CLI equivalent of clicking AWS's
# "Launch Stack" quick-create button in the Console.
# ------------------------------------------------------------------

set -e

REGION="us-east-1"
STACK_NAME="one-click-data-center"

read -sp "Enter a database username: " DB_USERNAME
echo
read -sp "Enter a database password (min 8 characters): " DB_PASSWORD
echo

aws cloudformation create-stack \
  --stack-name "$STACK_NAME" \
  --template-body file://infrastructure/one-click-template.yaml \
  --parameters ParameterKey=DBUsername,ParameterValue="$DB_USERNAME" ParameterKey=DBPassword,ParameterValue="$DB_PASSWORD" \
  --region "$REGION"

echo "Stack creation started. Watching progress..."
aws cloudformation wait stack-create-complete --stack-name "$STACK_NAME" --region "$REGION"

echo ""
echo "=== Data center is live ==="
aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
  --query 'Stacks[0].Outputs' --output table
