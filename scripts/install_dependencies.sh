#!/usr/bin/env bash
set -euo pipefail

Variables
TOMCAT_VERSION="9.0.90"
TOMCAT_TGZ="apache-tomcat-$TOMCAT_VERSION.tar.gz"
TOMCAT_URL="https://dlcdn.apache.org/tomcat/tomcat-9/v$TOMCAT_VERSION/bin/$TOMCAT_TGZ"
TOMCAT_DIR="/opt/tomcat"
JDK_PKG="openjdk-11-jdk"
USER_NAME="ubuntu" # change if your admin user differs

echo "==> Updating and upgrading the system..."
apt-get update -y
apt-get upgrade -y

echo "==> Installing prerequisites..."
apt-get install -y "$JDK_PKG" curl unzip ruby-full

echo "==> Installing AWS CodeDeploy agent..."
if ! command -v codedeploy-agent >/dev/null 2>&1; then
cd /tmp
wget -O codedeploy-install https://aws-codedeploy-us-east-1.s3.us-east-1.amazonaws.com/latest/install
chmod +x codedeploy-install
./codedeploy-install auto
systemctl enable codedeploy-agent
systemctl start codedeploy-agent
else
systemctl restart codedeploy-agent
fi

echo "==> Downloading and installing Apache Tomcat $TOMCAT_VERSION..."
mkdir -p "$TOMCAT_DIR"
cd /tmp
wget -q "$TOMCAT_URL"
tar -xzf "$TOMCAT_TGZ"
rm -rf "$TOMCAT_DIR"/*
mv "apache-tomcat-$TOMCAT_VERSION"/* "$TOMCAT_DIR"/
rm -rf "apache-tomcat-$TOMCAT_VERSION" "$TOMCAT_TGZ"

echo "==> Creating environment variables for Tomcat..."
PROFILE_SNIPPET='

Apache Tomcat
export CATALINA_HOME=/opt/tomcat
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$PATH:$CATALINA_HOME/bin"
'
if ! grep -q "export CATALINA_HOME=/opt/tomcat" /etc/profile; then
echo "$PROFILE_SNIPPET" >> /etc/profile
fi

Apply to current shell session
export CATALINA_HOME="$TOMCAT_DIR"
export JAVA_HOME="/usr/lib/jvm/java-11-openjdk-amd64"
export PATH="$PATH:$CATALINA_HOME/bin"

echo "==> Setting ownership and permissions..."
chown -R "$USER_NAME":"$USER_NAME" "$TOMCAT_DIR"
chmod +x "$TOMCAT_DIR"/bin/*.sh

echo "==> Creating systemd service for Tomcat..."
cat >/etc/systemd/system/tomcat.service <<'EOF'
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking
User=ubuntu
Group=ubuntu
Environment="CATALINA_HOME=/opt/tomcat"
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh
Restart=always

[Install]
WantedBy=multi-user.target
EOF

If user differs from "ubuntu", replace it in the service file
if [ "$USER_NAME" != "ubuntu" ]; then
sed -i "s/User=ubuntu/User=$USER_NAME/" /etc/systemd/system/tomcat.service
sed -i "s/Group=ubuntu/Group=$USER_NAME/" /etc/systemd/system/tomcat.service
fi

echo "==> Reloading systemd and starting Tomcat..."
systemctl daemon-reload
systemctl enable tomcat
systemctl start tomcat

echo "==> Deploying simple index.jsp to Tomcat ROOT app..."
cat >"$TOMCAT_DIR/webapps/ROOT/index.jsp" <<'EOF'
<%@ page contentType="text/html;charset=UTF-8" language="java" %>

<!DOCTYPE html> <html> <head> <meta charset="UTF-8"> <title>Index Page</title> </head> <body> <h1>Welcome to Tomcat!</h1> <p>This is the index.jsp page.</p> </body> </html> EOF chown "$USER_NAME":"$USER_NAME" "$TOMCAT_DIR/webapps/ROOT/index.jsp"
echo "==> Restarting Tomcat to serve the new page..."
systemctl restart tomcat

echo "==> Done."
echo "Verify: curl http://localhost:8080/ or open http://<server-ip>:8080/"

Notes:

If your OS is not Debian/Ubuntu, adjust package commands and JAVA_HOME path.

If your admin user is not “ubuntu”, set USER_NAME at the top before running.

provide me script in one file

provide me script in one file
Here’s a single-file bash script you can save as install_tomcat_codedeploy.sh. Run it with: sudo bash install_tomcat_codedeploy.sh

#!/usr/bin/env bash
set -euo pipefail

===== Configurable variables =====
TOMCAT_VERSION="9.0.90"
TOMCAT_DIR="/opt/tomcat"
JDK_PKG="openjdk-11-jdk"
ADMIN_USER="ubuntu" # change if your primary user differs
REGION="us-east-1" # CodeDeploy agent download region

==================================
echo "==> Updating and upgrading the system..."
apt-get update -y
apt-get upgrade -y

echo "==> Installing prerequisites..."
apt-get install -y "$JDK_PKG" curl unzip ruby-full wget

echo "==> Installing AWS CodeDeploy agent..."
if ! command -v codedeploy-agent >/dev/null 2>&1; then
cd /tmp
wget -O codedeploy-install "https://aws-codedeploy-${REGION}.s3.${REGION}.amazonaws.com/latest/install"
chmod +x codedeploy-install
./codedeploy-install auto
systemctl enable codedeploy-agent
systemctl start codedeploy-agent
else
systemctl restart codedeploy-agent
fi

echo "==> Downloading and installing Apache Tomcat $TOMCAT_VERSION..."
mkdir -p "$TOMCAT_DIR"
cd /tmp
TGZ="apache-tomcat-$TOMCAT_VERSION.tar.gz"
URL="https://dlcdn.apache.org/tomcat/tomcat-9/v$TOMCAT_VERSION/bin/$TGZ"
wget -q "$URL"
tar -xzf "$TGZ"
rm -rf "$TOMCAT_DIR"/*
mv "apache-tomcat-$TOMCAT_VERSION"/* "$TOMCAT_DIR"/
rm -rf "apache-tomcat-$TOMCAT_VERSION" "$TGZ"

echo "==> Setting permissions..."
chown -R "$ADMIN_USER":"$ADMIN_USER" "$TOMCAT_DIR"
chmod +x "$TOMCAT_DIR"/bin/*.sh

echo "==> Creating environment variables..."
PROFILE_SNIPPET='

Apache Tomcat
export CATALINA_HOME=/opt/tomcat
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$PATH:$CATALINA_HOME/bin"
'
if ! grep -q "export CATALINA_HOME=/opt/tomcat" /etc/profile; then
echo "$PROFILE_SNIPPET" >> /etc/profile
fi
export CATALINA_HOME="$TOMCAT_DIR"
export JAVA_HOME="/usr/lib/jvm/java-11-openjdk-amd64"
export PATH="$PATH:$CATALINA_HOME/bin"

echo "==> Creating systemd service for Tomcat..."
cat >/etc/systemd/system/tomcat.service <<'EOF'
[Unit]
Description=Apache Tomcat Web Application Container
After=network.target

[Service]
Type=forking
User=ubuntu
Group=ubuntu
Environment="CATALINA_HOME=/opt/tomcat"
Environment="JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh
Restart=always

[Install]
WantedBy=multi-user.target
EOF

if [ "$ADMIN_USER" != "ubuntu" ]; then
sed -i "s/User=ubuntu/User=$ADMIN_USER/" /etc/systemd/system/tomcat.service
sed -i "s/Group=ubuntu/Group=$ADMIN_USER/" /etc/systemd/system/tomcat.service
fi

echo "==> Reloading systemd and starting Tomcat..."
systemctl daemon-reload
systemctl enable tomcat
systemctl start tomcat

echo "==> Deploying sample index.jsp to ROOT app..."
cat >"$TOMCAT_DIR/webapps/ROOT/index.jsp" <<'EOF'
<%@ page contentType="text/html;charset=UTF-8" language="java" %>

<!DOCTYPE html> <html> <head> <meta charset="UTF-8"> <title>Index Page</title> </head> <body> <h1>Welcome to Tomcat!</h1> <p>This is the index.jsp page.</p> </body> </html> EOF chown "$ADMIN_USER":"$ADMIN_USER" "$TOMCAT_DIR/webapps/ROOT/index.jsp"
echo "==> Restarting Tomcat to serve the new page..."
systemctl restart tomcat

echo "==> Done. Test with: curl http://localhost:8080/ or open http://<server-ip>:8080/"
