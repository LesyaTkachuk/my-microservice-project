applications:
  - name: example-app
    namespace: default
    project: default
    source:
      repoURL: https://github.com/${username}/my-microservice-project.git
      path: charts/django-app
      targetRevision: lesson-10-db
      helm:
        valueFiles:
          - values.yaml
    destination:
      server: https://kubernetes.default.svc
      namespace: default
    syncPolicy:
      automated:
        prune: true
        selfHeal: true

repositories:
  - name: example-app
    url: https://github.com/${username}/my-django-app.git
    username: ${username}
    password: ${password}

repoConfig:
  insecure: "true"
  enableLfs: "true"