controller:
  image:
    registry: "docker.io"          
    repository: "jenkins/jenkins"  
    tag: "lts-jdk17"               
    pullPolicy: "IfNotPresent"     
  admin:
    username: admin
    password: admin123

  serviceType: LoadBalancer
  servicePort: 80
  service:
    port: 80
    targetPort: 8080

  serviceAccount:
    name: jenkins-sa
    create: false

  resources:
    limits:
      cpu: "500m"
      memory: "1Gi"
    requests:
      cpu: "250m"
      memory: "512Mi"

  persistentVolume:
    enabled: true
    storageClass: "ebs-sc"
    size: 10Gi

  installPlugins:
    - kubernetes:latest
    - workflow-aggregator:latest
    - git:latest
    - configuration-as-code:latest
    - credentials-binding:latest
    - github:latest
    - docker-plugin:latest
    - docker-workflow:latest
    - job-dsl:latest

  JCasC:
    configScripts:
      credentials: |
        credentials:
          system:
            domainCredentials:
              - credentials:
                  - usernamePassword:
                      scope: GLOBAL
                      id: github-token
                      username: ${username}
                      password: ${password}
                      description: GitHub PAT
      master-executors: |
        jenkins:
          numExecutors: 1
      seed-job: |
        jobs:
          - script: >
              job('seed-job') {
                description('Job to generate pipeline for Django project')
                scm {
                  git {
                    remote {
                      url('https://github.com/${username}/my-django-app.git')
                      credentials('github-token')
                    }
                    branches('*/master')
                  }
                }
                steps {
                  dsl {
                    text('''
                      pipelineJob("goit-django-docker") {
                        definition {
                          cpsScm {
                            scm {
                              git {
                                remote {
                                  url("https://github.com/${username}/my-django-app.git")
                                  credentials("github-token")
                                }
                                branches("*/master")
                              }
                            }
                          }
                        }
                      }
                    ''')
                  }
                }
              }

