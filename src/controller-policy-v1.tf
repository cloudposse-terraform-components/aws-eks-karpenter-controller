#####
# Additional controller permissions required by Karpenter 1.x.
#
# These are kept in a separate managed policy, attached to the controller role next to the
# main policy in controller-policy.tf, because the main policy is close to the 6,144 character
# limit for a managed IAM policy. With a long cluster name and the interruption handler enabled,
# adding these statements to it would push it over. See:
#   https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html#reference_iam-quotas-entities
#
# Reference: the Karpenter v1.x CloudFormation template
#   https://karpenter.sh/docs/reference/cloudformation/
#

locals {
  controller_policy_v1_json = <<-EndOfPolicy
        {
          "Version": "2012-10-17",
          "Statement": [
            {
              "Sid": "AllowScopedEC2InstanceAccessActionsV1",
              "Effect": "Allow",
              "Resource": [
                "arn:${local.aws_partition}:ec2:${var.region}:*:capacity-reservation/*",
                "arn:${local.aws_partition}:ec2:${var.region}:*:placement-group/*"
              ],
              "Action": [
                "ec2:RunInstances",
                "ec2:CreateFleet"
              ]
            },
            {
              "Sid": "AllowRegionalReadActionsV1",
              "Effect": "Allow",
              "Resource": "*",
              "Action": [
                "ec2:DescribeCapacityReservations",
                "ec2:DescribeInstanceStatus",
                "ec2:DescribePlacementGroups"
              ],
              "Condition": {
                "StringEquals": {
                  "aws:RequestedRegion": "${var.region}"
                }
              }
            },
            {
              "Sid": "AllowUnscopedInstanceProfileListAction",
              "Effect": "Allow",
              "Resource": "*",
              "Action": "iam:ListInstanceProfiles"
            },
            {
              "Sid": "AllowZonalShiftStatusReadOnly",
              "Effect": "Allow",
              "Resource": "*",
              "Action": "arc-zonal-shift:GetManagedResource",
              "Condition": {
                "StringEquals": {
                  "arc-zonal-shift:ResourceIdentifier": "${local.eks_cluster_arn}"
                }
              }
            }
          ]
        }
  EndOfPolicy
}

resource "aws_iam_policy" "v1" {
  count = local.enabled ? 1 : 0

  name        = "${module.this.id}-v1"
  description = "Additional Karpenter controller permissions required by Karpenter 1.x"
  policy      = local.controller_policy_v1_json
  tags        = module.this.tags
}

resource "aws_iam_role_policy_attachment" "v1" {
  count = local.enabled ? 1 : 0

  role       = module.karpenter.service_account_role_name
  policy_arn = one(aws_iam_policy.v1[*].arn)
}
