variable "name_prefix" {
  description = "Prefix used for globally unique bucket names."
  type        = string
}

variable "common_tags" {
  description = "Tags applied to both buckets."
  type        = map(string)
}
