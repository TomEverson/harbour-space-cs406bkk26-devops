pipeline {
  agent any
  parameters {
    // Public IP of the EC2 instance: `terraform -chdir=terraform output -raw public_ip`
    string(name: 'EC2_HOST', defaultValue: 'EC2_PUBLIC_IP', description: 'Public IP of the EC2 instance')
  }
  environment {
    // accept-new: trust the host key the first time, then refuse if it ever changes.
    SSH_OPTS = '-o BatchMode=yes -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes -o ConnectTimeout=10'
  }
  stages {
    stage('Build') {
      steps {
        // t2.micro is x86_64, so build for linux/amd64 whatever Jenkins runs on.
        sh 'export PATH=$PATH:/usr/local/go/bin && go version && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o main main.go'
      }
    }
    stage('Deploy to EC2') {
      steps {
        withCredentials([sshUserPrivateKey(credentialsId: 'ec2-ssh',
                          keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER')]) {
          sh '''
            set -e
            scp $SSH_OPTS -i "$SSH_KEY" main deploy/myapp.service deploy/remote-install.sh "$SSH_USER@$EC2_HOST:/tmp/"
            ssh $SSH_OPTS -i "$SSH_KEY" "$SSH_USER@$EC2_HOST" 'bash /tmp/remote-install.sh'
          '''
        }
      }
    }
    stage('Health check') {
      steps {
        // Same check as the dashboard: curl the public IP from outside AWS.
        sh '''
          for i in $(seq 1 15); do
            if curl -fsS --max-time 3 "http://$EC2_HOST:4444/" | grep -q '"Name": *"Hello"'; then
              echo "healthy"; exit 0
            fi
            echo "attempt $i failed, retrying"; sleep 2
          done
          exit 1
        '''
      }
    }
  }
}
