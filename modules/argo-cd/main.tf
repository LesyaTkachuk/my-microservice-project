data "template_file" "argocd_values" {
  template = file("${path.module}/charts/values.yaml.tpl")
  vars = {
    username = var.github_username
    password = var.github_password
  }
}

resource "local_file" "argocd_values_yaml" {
  content  = data.template_file.argocd_values.rendered
  filename = "${path.module}/charts/values.yaml"
}
