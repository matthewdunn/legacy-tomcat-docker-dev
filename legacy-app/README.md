# Your Application Source Code Goes Here

This directory should contain your legacy Struts 2 application source code.

## Expected Structure

```
legacy-app/
├── WEB-INF/
│   ├── src/                    # Your Java source files
│   │   ├── build.xml          # Ant build script
│   │   └── org/               # Java packages
│   ├── lib/                   # JAR dependencies
│   ├── classes/              # Compiled classes (auto-generated)
│   └── web.xml               # Web application configuration
├── web/                      # JSP files and web resources
├── pages/                    # Additional page resources
├── css/                      # Stylesheets
├── jscript/                  # JavaScript files
├── fonts/                    # Font files
└── vue/                      # Vue.js components (if any)
```

## Setup Instructions

1. **Copy your existing application source** to this directory
2. **Ensure your build.xml** is in `WEB-INF/src/build.xml`
3. **Update database configuration** in your application config files
4. **Start development** with `start-dev.cmd`

## What Gets Monitored

The Docker environment automatically watches these directories for changes:
- `WEB-INF/src/` - Java files trigger automatic compilation
- `web/`, `pages/`, `css/`, `jscript/`, `fonts/`, `vue/` - Static files are copied immediately

## Notes

- The `classes/` directory is auto-generated during builds
- Don't commit build outputs to version control
- Your application should deploy to the `/mcms` context path