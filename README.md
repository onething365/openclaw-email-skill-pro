### 下载安装脚本 
email-install.sh
 运行：
```
chmod +x email-install.sh
./email-install.sh
cd openclaw-email-skill-pro/email
npm install
cp config.example.json config.json
// 放到openclaw的目录中
mv openclaw-email-skill-pro ~/.openclaw/skills/
```

### 编辑 config.json 填入你的邮箱信息：
```
"163": {
  "email": "yourname@163.com",
  "password": "你的授权码",  // 注意：不是登录密码
  "imap": "imap.163.com",
  "imap_port": 993,
  "smtp": "smtp.163.com",
  "smtp_port": 465
}
"gmail": {
  "email": "yourname@gmail.com",
  "password": "你的应用专用密码",
  "imap": "imap.gmail.com",
  "imap_port": 993,
  "smtp": "smtp.gmail.com",
  "smtp_port": 465
}
```

### 运行示例

```
# 查看最新10封邮件
node email.js 163 inbox

# 阅读第5封邮件
node email.js 163 read 5

# 搜索包含"会议"的邮件
node email.js 163 search 会议

# 发送邮件
node email.js 163 send colleague@company.com "Hello" "邮件内容"

# 下载附件
node email.js 163 attachments 3

# 删除邮件
node email.js 163 delete 2
```