#!/bin/bash

sudo apt-get update
sudo apt-get install nginx -y
sudo systemctl start nginx
sudo systemctl enable nginx

# if i want to echo message
echo "<h1> This is the Project where i make my infra in module  :) </h1>" | sudo tee /var/www/html/index.html 