provider "aws" {
  region = var.region

  # Profile is deprecated in favor of terraform_role_arn. When profiles are not in use, terraform_profile_name is null.
  profile = module.iam_roles.terraform_profile_name

  dynamic "assume_role" {
    # module.iam_roles.terraform_role_arn may be null, in which case do not assume a role.
    for_each = compact([module.iam_roles.terraform_role_arn])
    content {
      role_arn = assume_role.value
    }
  }
}

module "iam_roles" {
  source  = "../../account-map/modules/iam-roles"
  context = module.this.context
}

variable "account_map_enabled" {
  type        = bool
  description = "Enable the account map component lookup. When disabled, use the `eks` variable to provide static EKS cluster configuration. The EKS remote-state lookup also runs when the component itself is disabled; set this to `false` to skip it, for example when the EKS component no longer exists."
  default     = true
}
