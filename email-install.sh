#!/usr/bin/env bash

set -e

PROJECT="openclaw-email-skill-pro"

echo "Creating project in current directory..."

mkdir -p $PROJECT/email/commands
mkdir -p $PROJECT/email/lib

########################################
# README
########################################

cat > $PROJECT/README.md << 'EOF'
OpenClaw Email Skill Pro

Commands:

email <provider> inbox
email <provider> read <id>
email <provider> search <keyword>
email <provider> send <to> <subject> <text>
email <provider> attachments <id>
email <provider> delete <id>

Install dependencies:

cd email
npm install

Example:

node email.js 163 inbox
EOF

########################################
# skill.json
########################################

cat > $PROJECT/email/skill.json << 'EOF'
{
  "name": "email",
  "description": "Unified Email Skill Pro",
  "version": "2.0.0",
  "entry": "email.js"
}
EOF

########################################
# package.json
########################################

cat > $PROJECT/email/package.json << 'EOF'
{
  "name": "openclaw-email-skill-pro",
  "version": "2.0.0",
  "type": "commonjs",
  "main": "email.js",
  "dependencies": {
    "imap-simple": "^5.1.0",
    "nodemailer": "^6.9.0",
    "mailparser": "^3.6.0"
  }
}
EOF

########################################
# config example
########################################

cat > $PROJECT/email/config.example.json << 'EOF'
{
  "163": {
    "email": "your@163.com",
    "password": "AUTH_CODE",
    "imap": "imap.163.com",
    "imap_port": 993,
    "smtp": "smtp.163.com",
    "smtp_port": 465
  },

  "gmail": {
    "email": "your@gmail.com",
    "password": "APP_PASSWORD",
    "imap": "imap.gmail.com",
    "imap_port": 993,
    "smtp": "smtp.gmail.com",
    "smtp_port": 465
  },

  "outlook": {
    "email": "your@outlook.com",
    "password": "APP_PASSWORD",
    "imap": "outlook.office365.com",
    "imap_port": 993,
    "smtp": "smtp.office365.com",
    "smtp_port": 587
  }
}
EOF

########################################
# email.js
########################################

cat > $PROJECT/email/email.js << 'EOF'
#!/usr/bin/env node

const fs=require("fs")
const path=require("path")

const inbox=require("./commands/inbox")
const read=require("./commands/read")
const search=require("./commands/search")
const send=require("./commands/send")
const attachments=require("./commands/attachments")
const del=require("./commands/delete")

const configPath=path.join(__dirname,"config.json")

if(!fs.existsSync(configPath)){
  console.log("Missing config.json (copy config.example.json)")
  process.exit(1)
}

const config=JSON.parse(fs.readFileSync(configPath))

const provider=process.argv[2]
const command=process.argv[3]

if(!provider || !config[provider]){
  console.log("Usage: email <provider> <command>")
  process.exit()
}

const account=config[provider]

async function main(){

  if(command==="inbox") return inbox(account)
  if(command==="read") return read(account,process.argv[4])
  if(command==="search") return search(account,process.argv[4])
  if(command==="send") return send(account,process.argv[4],process.argv[5],process.argv[6])
  if(command==="attachments") return attachments(account,process.argv[4])
  if(command==="delete") return del(account,process.argv[4])

  console.log("Unknown command")
}

main()
EOF

########################################
# imap lib
########################################

cat > $PROJECT/email/lib/imap.js << 'EOF'
const imaps=require("imap-simple")

async function connect(account){

  const config={
    imap:{
      user:account.email,
      password:account.password,
      host:account.imap,
      port:account.imap_port,
      tls:true,
      authTimeout:15000,
      tlsOptions:{
        rejectUnauthorized:false
      }
    }
  }

  try {
    const conn=await imaps.connect(config)
    
    // 获取底层的imap连接
    const imap=conn.imap
    
    // 发送IMAP ID命令，提供客户端身份信息
    console.log("发送IMAP ID命令...")
    imap.id({
      name:"OpenClaw Email Client",
      version:"1.0.0",
      vendor:"OpenClaw",
      contact:account.email
    })
    
    // 延迟一下，确保ID命令发送完成
    await new Promise(resolve=>setTimeout(resolve,500))
    
    console.log("打开收件箱...")
    await conn.openBox("INBOX")
    
    return conn
  } catch (error) {
    console.error("IMAP连接失败:", error.message)
    if(error.message.includes("Unsafe Login")){
      console.error("解决方案: 确保发送了IMAP ID命令")
    }
    throw error
  }
}

module.exports=connect
EOF

########################################
# inbox
########################################

cat > $PROJECT/email/commands/inbox.js << 'EOF'
const connect=require("../lib/imap")

module.exports=async function(account){

  const conn=await connect(account)

  const messages=await conn.search(["ALL"],{
    bodies:["HEADER.FIELDS (FROM SUBJECT DATE)"],
    struct:true
  })

  const last=messages.slice(-10)

  last.forEach((m,i)=>{
    const h=m.parts[0].body
    const from=h.from ? h.from[0] : ""
    const subject=h.subject ? h.subject[0] : ""
    console.log(i+1,from,"-",subject)
  })

  conn.end()
}
EOF

########################################
# read
########################################

cat > $PROJECT/email/commands/read.js << 'EOF'
const connect=require("../lib/imap")
const {simpleParser}=require("mailparser")

module.exports=async function(account,id){

  const conn=await connect(account)

  const messages=await conn.search(["ALL"],{
    bodies:[""],
    struct:true
  })

  const msg=messages[messages.length-id]
  const part=msg.parts.find(p=>p.which==="")

  const parsed=await simpleParser(part.body)

  console.log("From:",parsed.from.text)
  console.log("Subject:",parsed.subject)
  console.log(parsed.text)

  conn.end()
}
EOF

########################################
# search
########################################

cat > $PROJECT/email/commands/search.js << 'EOF'
const connect=require("../lib/imap")

module.exports=async function(account,keyword){

  const conn=await connect(account)

  const messages=await conn.search(["TEXT",keyword],{
    bodies:["HEADER.FIELDS (FROM SUBJECT)"],
    struct:true
  })

  messages.forEach(m=>{
    const h=m.parts[0].body
    console.log((h.from?h.from[0]:""),"-",(h.subject?h.subject[0]:""))
  })

  conn.end()
}
EOF

########################################
# send
########################################

cat > $PROJECT/email/commands/send.js << 'EOF'
const nodemailer=require("nodemailer")

module.exports=async function(account,to,subject,text){

  const transporter=nodemailer.createTransport({
    host:account.smtp,
    port:account.smtp_port,
    secure:account.smtp_port===465,
    auth:{user:account.email,pass:account.password}
  })

  await transporter.sendMail({
    from:account.email,
    to,
    subject,
    text
  })

  console.log("Mail sent")
}
EOF

########################################
# attachments
########################################

cat > $PROJECT/email/commands/attachments.js << 'EOF'
const connect=require("../lib/imap")
const {simpleParser}=require("mailparser")
const fs=require("fs")

module.exports=async function(account,id){

  const conn=await connect(account)

  const messages=await conn.search(["ALL"],{
    bodies:[""],
    struct:true
  })

  const msg=messages[messages.length-id]
  const part=msg.parts.find(p=>p.which==="")

  const parsed=await simpleParser(part.body)

  if(!parsed.attachments.length){
    console.log("No attachments")
  }

  parsed.attachments.forEach(a=>{
    fs.writeFileSync(a.filename,a.content)
    console.log("Saved:",a.filename)
  })

  conn.end()
}
EOF

########################################
# delete
########################################

cat > $PROJECT/email/commands/delete.js << 'EOF'
const connect=require("../lib/imap")

module.exports=async function(account,id){

  const conn=await connect(account)

  const messages=await conn.search(["ALL"],{
    bodies:["HEADER"],
    struct:true
  })

  const msg=messages[messages.length-id]

  await conn.addFlags(msg.attributes.uid,"\\\\Deleted")
  await conn.imap.expunge()

  console.log("Deleted")

  conn.end()
}
EOF

chmod +x $PROJECT/email/email.js

echo ""
echo "Project generated:"
echo ""
echo "$PROJECT"
echo ""
echo "Next:"
echo "cd $PROJECT/email"
echo "npm install"
echo "cp config.example.json config.json"