#!/bin/bash
# Start Django server for admin dashboard
cd /home/lig/Desktop/salarypilot_v3_final/salarypilot/backend
source venv/bin/activate
echo "Starting Django server on port 8000..."
python manage.py runserver 0.0.0.0:8000 > /tmp/django_admin.log 2>&1 &
echo "Server starting... Check /tmp/django_admin.log for details"
sleep 2
echo "Testing admin dashboard..."
curl -s -I http://localhost:8000/admin-dashboard/login/ 2>&1 | head -5
echo ""
echo "Admin Dashboard URL: http://localhost:8000/admin-dashboard/login/"
echo "Username: admin"
echo "Password: admin123"
