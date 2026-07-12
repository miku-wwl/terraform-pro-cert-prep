variable "run_id" {
  description = "Unique resource suffix."
  type        = string
}

variable "network_contract" {
  description = "Minimal values published by network state."
  type = object({
    vpc_id            = string
    subnet_id         = string
    security_group_id = string
  })
}

variable "tags" {
  description = "Tags common to application resources."
  type        = map(string)
}
