import ipaddress
import json
import os
from pathlib import Path
import subprocess

ip = subprocess.check_output(['terraform', '-chdir=infra', 'output', '-raw', 'instance_public_ip'], text=True).strip()
ipaddress.IPv4Address(ip)
Path('ansible/inventory.ini').write_text(f'[exam]\n{ip} ansible_user=ubuntu\n', encoding='utf-8')
Path('ansible/deploy-vars.json').write_text(json.dumps({'exam_image':os.environ['EXAM_IMAGE']}), encoding='utf-8')
with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
    output.write(f'ip={ip}\n')
