# Legacy Tomcat Application - Modern Docker Development Environment

A complete containerized development workflow for legacy Struts 2 applications, providing automatic compilation, hot reload, and one-command startup.

## 🎯 Overview

Transform your legacy Java web application development with:
- **🚀 Zero Local Dependencies** - No Java, Ant, or Tomcat installation required
- **⚡ Automatic Compilation** - Files compile when saved (3-5 seconds)
- **🔥 Instant Hot Reload** - JSP and resource changes reflect immediately  
- **🎮 One-Command Startup** - `start-dev.cmd` gets everything running
- **🐛 Remote Debugging** - IntelliJ debugging on port 8000
- **🔐 Authentication Ready** - Built-in user management

## 🏗️ Architecture

### Unified Container Design
A single optimized container that combines build tools and runtime:

```
┌─────────────────────────────────────────┐
│           Docker Container              │
│  ┌─────────────┐  ┌─────────────────┐   │
│  │   Tomcat 9  │  │  Build Tools    │   │
│  │   (Runtime) │  │  (Ant + Watch)  │   │
│  └─────────────┘  └─────────────────┘   │
│         │                  │            │
│    Port 8080          File Monitor      │
│    Application        Auto-Compile      │
└─────────────────────────────────────────┘
          │                  │
    ┌──────────┐    ┌─────────────┐
    │ Browser  │    │ Your Source │
    │localhost │    │   Files     │
    │:8080     │    │             │
    └──────────┘    └─────────────┘
```

## 🚀 Quick Start

### Prerequisites
- **Docker Desktop** installed and running
- **Your application source code**

### 5-Minute Setup

1. **Get the project structure**
   ```bash
   git clone <this-repository>
   cd docker-workflow
   ```

2. **Add your application**
   ```
   Copy your legacy application to the legacy-app/ directory:
   
   legacy-app/
   ├── WEB-INF/
   │   ├── src/          # Your Java source files
   │   ├── lib/          # JAR dependencies  
   │   └── web.xml
   ├── web/              # JSP files
   └── pages/            # Other web resources
   ```

3. **Configure database** (edit `.env`)
   ```env
   DB_HOST=your-database-server
   DB_NAME=your-database  
   DB_USER=your-username
   DB_PASSWORD=your-password
   ```

4. **Add JDBC drivers**
   ```
   Copy your database JDBC drivers to:
   .docker/lib/
   ```

5. **Start development**
   ```cmd
   start-dev.cmd
   ```

6. **Access your application**
   - **URL:** http://localhost:8080/mcms/
   - **Login:** sysadm / password

## 🛠️ Daily Development Workflow

### Starting Development
```cmd
# Windows
start-dev.cmd

# Or manually
docker-compose -f docker-compose-unified.yml up
```

### Development Loop
1. **Edit files** in your IDE
2. **Save changes** → Automatic compilation
3. **Refresh browser** → See changes immediately
4. **Debug** → Attach IDE to localhost:8000

### File Change Response Times
| File Type | Processing Time | What Happens |
|-----------|----------------|--------------|
| **JSP/HTML** | Instant | Direct copy to server |
| **CSS/JS** | Instant | Direct copy, refresh browser |
| **Java** | 3-5 seconds | Auto-compile + hot reload |
| **Config** | Manual restart | Requires container restart |

### Stopping Development
```cmd
# Stop (preserves data for tomorrow)
stop-dev.cmd

# Complete cleanup (fresh start)
clean-dev.cmd
```

## 🔧 Configuration

### Environment Variables (`.env`)
```env
# Database Configuration
DB_HOST=your-sql-server.com
DB_NAME=your-database
DB_USER=your-username
DB_PASSWORD=your-password
DB_HOST_IP=192.168.1.100

# Development Settings
DEV_MODE=hot
DEBUG_PORT=8000
TOMCAT_PORT=8080

# JVM Memory Settings (adjust for your machine)
HEAP_SIZE=2048m
MIN_HEAP=1024m
```

### User Authentication
Default credentials are configured in `.docker/config/tomcat-users.xml`:

```xml
<user username="sysadm" password="password" roles="webuser"/>
```

To add more users, edit this file and rebuild:
```cmd
docker-compose -f docker-compose-unified.yml up --build
```

## 🐛 Debugging Setup

### IntelliJ IDEA Remote Debugging
1. **Create Debug Configuration:**
   - Run → Edit Configurations → Add → Remote JVM Debug
   - **Host:** `localhost`
   - **Port:** `8000`
   - **Use module classpath:** [Your project]

2. **Start Debugging:**
   - Ensure container is running
   - Click debug button in IntelliJ
   - Set breakpoints normally

## 📁 Project Structure

```
docker-workflow/
├── .docker/                      # Docker configuration
│   ├── Dockerfile.unified        # Container definition
│   ├── config/
│   │   ├── server.xml            # Tomcat configuration
│   │   └── tomcat-users.xml      # User authentication
│   ├── scripts/
│   │   ├── unified-entrypoint.sh # Container startup
│   │   └── unified-watcher.sh    # File monitoring
│   └── lib/                      # JDBC drivers (add yours here)
├── legacy-app/                   # Your application source code
│   ├── WEB-INF/src/             # Java source files
│   ├── web/                     # JSP files
│   └── pages/                   # Web resources
├── docker-compose-unified.yml   # Container orchestration
├── .env                         # Environment configuration
├── start-dev.cmd               # Start development
├── stop-dev.cmd                # Stop development  
├── clean-dev.cmd               # Complete cleanup
└── README.md                   # This file
```

## 🔧 Troubleshooting

### Common Issues

**🚫 Application not accessible**
```bash
# Check container status
docker ps

# View logs
docker logs -f legacy-app-unified

# Restart
clean-dev.cmd
start-dev.cmd
```

**🐌 Slow compilation**
```bash
# Increase memory in .env
HEAP_SIZE=4096m
MIN_HEAP=2048m

# Then restart
docker-compose -f docker-compose-unified.yml up --build
```

**🔐 Login issues**
- Default: sysadm / password
- Check `.docker/config/tomcat-users.xml`
- Rebuild after changes

**🗄️ Database connection issues**
- Verify `.env` settings
- Ensure database server allows connections
- Check network connectivity

### Viewing Logs
```bash
# Application logs
docker logs -f legacy-app-unified

# Build/compilation logs
docker exec legacy-app-unified tail -f /app/logs/watcher.log

# Tomcat logs
docker exec legacy-app-unified tail -f /usr/local/tomcat/logs/catalina.out
```

### Advanced Debugging
```bash
# Access container shell
docker exec -it legacy-app-unified bash

# Check running processes
docker exec legacy-app-unified ps aux

# Monitor file changes
docker exec legacy-app-unified tail -f /app/logs/watcher.log
```

## 🏆 Performance Features

### Build Optimizations
- **Incremental Compilation** - Only changed files rebuild
- **Smart File Watching** - Ignores build outputs
- **Optimized JVM Settings** - Tuned for development speed
- **Container Efficiency** - Single container design

### Memory Management
- **Configurable Heap** - Adjust via environment variables
- **G1 Garbage Collector** - Better performance
- **Container-Aware JVM** - Optimal resource usage

## 📊 Migration Benefits

### Before (Local Development)
```
❌ Requires local Java 8 installation
❌ Requires local Ant installation  
❌ Requires local Tomcat server setup
❌ Manual compilation and deployment
❌ Environment-specific configurations
❌ Complex team onboarding
❌ "Works on my machine" problems
```

### After (Docker Development)
```
✅ Zero local dependencies
✅ Consistent environment for all developers
✅ Automatic compilation and deployment
✅ One-command startup
✅ Easy team onboarding (5 minutes)
✅ Reproducible builds across all machines
✅ Isolated from host system
```

## 🚀 Advanced Usage

### Custom Configuration
```bash
# Use custom environment file
docker-compose -f docker-compose-unified.yml --env-file .env.production up

# Override specific settings
HEAP_SIZE=4096m docker-compose -f docker-compose-unified.yml up
```

### Performance Monitoring
```bash
# Monitor resource usage
docker stats legacy-app-unified

# Check application health
curl http://localhost:8080/mcms/

# JMX monitoring (if enabled)
# Connect to localhost:9999
```

### Backup and Recovery
```bash
# Backup your work
docker commit legacy-app-unified my-app-backup

# Restore from backup
docker run -it my-app-backup bash
```

## 🤝 Contributing

1. Fork this repository
2. Make your improvements
3. Test with a real legacy application
4. Submit a pull request

## 📄 License

MIT License - Feel free to use and modify for your projects.

## 🆘 Support

### Getting Help
1. Check logs: `docker logs legacy-app-unified`
2. Review troubleshooting section above
3. Create an issue with:
   - Your operating system
   - Error messages
   - Steps to reproduce
   - Container logs

### Success Metrics
You know it's working when:
- ✅ `start-dev.cmd` completes without errors
- ✅ Application loads at http://localhost:8080/mcms/
- ✅ Login page appears
- ✅ You can login with sysadm/password
- ✅ File changes trigger automatic recompilation
- ✅ Browser refresh shows your changes

---

**🎉 Congratulations!** You now have a modern, containerized development environment for your legacy application. No more "works on my machine" – it works everywhere!