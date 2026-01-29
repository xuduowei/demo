#!/usr/bin/env bash
# ----------------------------------------------------------------------
# 生成 Spring Boot 登录示例项目并压缩为 login-demo.zip
# 依赖：bash（Linux/macOS/WSL）或 Git Bash（Windows）
# ----------------------------------------------------------------------
set -e

# 1️⃣ 定义项目根目录名
PROJECT="login-demo"

# 2️⃣ 若目录已存在则先删掉（避免残留）
if [ -d "$PROJECT" ]; then
  echo "删除已有的 $PROJECT 目录..."
  rm -rf "$PROJECT"
fi

# 3️⃣ 创建目录结构
mkdir -p "$PROJECT/src/main/java/com/example/demo"
mkdir -p "$PROJECT/src/main/resources/templates/admin"

# 4️⃣ 写入 pom.xml
cat > "$PROJECT/pom.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0
                             https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <groupId>com.example</groupId>
    <artifactId>demo</artifactId>
    <version>0.0.1-SNAPSHOT</version>
    <name>demo</name>
    <description>Simple login demo (Spring Boot 3.5.10, JDK 17)</description>

    <properties>
        <java.version>17</java.version>
        <spring.boot.version>3.5.10</spring.boot.version>
    </properties>

    <dependencies>
        <!-- Spring Boot starter -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter</artifactId>
            <version>${spring.boot.version}</version>
        </dependency>

        <!-- Web MVC -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>

        <!-- Thymeleaf -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-thymeleaf</artifactId>
        </dependency>

        <!-- JDBC Template -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-jdbc</artifactId>
        </dependency>

        <!-- MySQL driver -->
        <dependency>
            <groupId>com.mysql</groupId>
            <artifactId>mysql-connector-j</artifactId>
            <scope>runtime</scope>
        </dependency>

        <!-- Test (optional) -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-test</artifactId>
            <scope>test</scope>
        </dependency>
    </dependencies>

    <build>
        <plugins>
            <!-- Spring Boot Maven plugin -->
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
                <version>${spring.boot.version}</version>
            </plugin>
        </plugins>
    </build>
</project>
EOF

# 5️⃣ 写入 Application.java
cat > "$PROJECT/src/main/java/com/example/demo/Application.java" <<'EOF'
package com.example.demo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Spring Boot 主入口
 */
@SpringBootApplication
public class Application {
    public static void main(String[] args) {
        SpringApplication.run(Application.class, args);
    }
}
EOF

# 6️⃣ 写入 LoginService.java
cat > "$PROJECT/src/main/java/com/example/demo/LoginService.java" <<'EOF'
package com.example.demo;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * 纯 JDBC Service（无 entity、无 impl）
 */
@Service
public class LoginService {

    private final JdbcTemplate jdbcTemplate;

    public LoginService(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
        initTableIfNeeded(); // 启动时确保 users 表已创建
    }

    /**
     * 验证用户名密码（明文对比，仅示例，实际请使用加密）。
     */
    public boolean authenticate(String username, String password) {
        String sql = "SELECT COUNT(*) FROM users WHERE username = ? AND password = ?";
        Integer cnt = jdbcTemplate.queryForObject(sql, Integer.class, username, password);
        return cnt != null && cnt > 0;
    }

    /**
     * 初始化 users 表并插入默认管理员（admin / admin）。
     */
    private void initTableIfNeeded() {
        // 创建表（若不存在）
        jdbcTemplate.execute(
                "CREATE TABLE IF NOT EXISTS users (" +
                        "id BIGINT AUTO_INCREMENT PRIMARY KEY," +
                        "username VARCHAR(50) NOT NULL UNIQUE," +
                        "password VARCHAR(100) NOT NULL" +
                        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
        );

        // 若 admin 不存在则插入
        Integer exists = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM users WHERE username = 'admin'", Integer.class);
        if (exists == null || exists == 0) {
            jdbcTemplate.update(
                    "INSERT INTO users (username, password) VALUES (?, ?)",
                    "admin", "admin");
        }
    }
}
EOF

# 7️⃣ 写入 LoginController.java
cat > "$PROJECT/src/main/java/com/example/demo/LoginController.java" <<'EOF'
package com.example.demo;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

/**
 * 负责登录、注销以及 admin 首页的控制器
 */
@Controller
public class LoginController {

    private final LoginService loginService;

    public LoginController(LoginService loginService) {
        this.loginService = loginService;
    }

    /** 登录页（GET） */
    @GetMapping({"/", "/login"})
    public String loginPage(@RequestParam(value = "error", required = false) String error,
                            Model model) {
        if (error != null) {
            model.addAttribute("msg", "用户名或密码错误！");
        }
        return "login";
    }

    /** 处理登录表单（POST） */
    @PostMapping("/login")
    public String doLogin(@RequestParam String username,
                          @RequestParam String password,
                          HttpServletRequest request) {
        if (loginService.authenticate(username, password)) {
            // 登录成功，把用户名放入 session
            HttpSession session = request.getSession();
            session.setAttribute("username", username);
            return "redirect:/admin/index";
        }
        // 登录失败，回到登录页并携带错误参数
        return "redirect:/login?error=true";
    }

    /** 退出登录 */
    @GetMapping("/logout")
    public String logout(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate(); // 销毁会话
        }
        return "redirect:/login";
    }

    /** admin 首页（受拦截器保护） */
    @GetMapping("/admin/index")
    public String adminIndex(HttpSession session, Model model) {
        // 正常情况下这里一定有 username
        String username = (String) session.getAttribute("username");
        model.addAttribute("username", username);
        return "admin/index";
    }
}
EOF

# 8️⃣ 写入 SecurityInterceptor.java
cat > "$PROJECT/src/main/java/com/example/demo/SecurityInterceptor.java" <<'EOF'
package com.example.demo;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * 拦截器：检查是否已登录（Session 中是否有 username）
 * 未登录会重定向到登录页
 */
@Component
public class SecurityInterceptor implements HandlerInterceptor {

    @Override
    public boolean preHandle(HttpServletRequest request,
                             HttpServletResponse response,
                             Object handler) throws Exception {
        String uri = request.getRequestURI();

        // 放行登录相关页面和静态资源
        if (uri.startsWith("/login") || uri.equals("/") ||
            uri.startsWith("/css/") || uri.startsWith("/js/") || uri.startsWith("/images/")) {
            return true;
        }

        // 拦截 /admin/** 路径
        if (uri.startsWith("/admin")) {
            HttpSession session = request.getSession(false);
            if (session != null && session.getAttribute("username") != null) {
                // 已登录
                return true;
            } else {
                // 未登录，跳转到登录页
                response.sendRedirect(request.getContextPath() + "/login");
                return false;
            }
        }

        // 其他请求直接放行
        return true;
    }
}
EOF

# 9️⃣ 写入 WebMvcConfig.java（注册拦截器）
cat > "$PROJECT/src/main/java/com/example/demo/WebMvcConfig.java" <<'EOF'
package com.example.demo;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.*;

@Configuration
public class WebMvcConfig implements WebMvcConfigurer {

    private final SecurityInterceptor securityInterceptor;

    @Autowired
    public WebMvcConfig(SecurityInterceptor securityInterceptor) {
        this.securityInterceptor = securityInterceptor;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        // 拦截所有 /admin/** 请求
        registry.addInterceptor(securityInterceptor)
                .addPathPatterns("/admin/**")
                .excludePathPatterns("/login", "/logout", "/css/**", "/js/**", "/images/**");
    }
}
EOF

# 10️⃣ 写入 application.properties
cat > "$PROJECT/src/main/resources/application.properties" <<'EOF'
# ==============================
#   MySQL 8.0 DataSource
# ==============================
spring.datasource.url=jdbc:mysql://localhost:3306/demo?useSSL=false&serverTimezone=UTC
spring.datasource.username=root          # 改为您本机的用户名
spring.datasource.password=123456       # 改为您本机的密码
spring.datasource.driver-class-name=com.mysql.cj.jdbc.Driver

# ==============================
#   Thymeleaf
# ==============================
spring.thymeleaf.prefix=classpath:/templates/
spring.thymeleaf.suffix=.html
spring.thymeleaf.cache=false    # 开发阶段关闭缓存，便于调试

# ==============================
#   Logging
# ==============================
logging.level.org.springframework.jdbc=DEBUG
EOF

# 11️⃣ 写入 login.html
cat > "$PROJECT/src/main/resources/templates/login.html" <<'EOF'
<!DOCTYPE html>
<html xmlns:th="http://www.thymeleaf.org">
<head>
    <meta charset="UTF-8">
    <title>登录 - Demo</title>
    <style>
        body {font-family: Arial, sans-serif; background:#f5f5f5;}
        .login-box {
            width: 320px; margin: 120px auto; padding: 30px;
            background:#fff; border-radius:8px; box-shadow:0 2px 8px rgba(0,0,0,.1);
        }
        .login-box h2 {margin-bottom:20px; text-align:center;}
        .login-box input[type=text],
        .login-box input[type=password]{
            width:100%; padding:10px; margin:10px 0; border:1px solid #ddd; border-radius:4px;
        }
        .login-box button{
            width:100%; padding:10px; background:#1976d2; color:#fff;
            border:none; border-radius:4px; cursor:pointer;
        }
        .error {color:#d32f2f; text-align:center; margin-top:10px;}
    </style>
</head>
<body>
<div class="login-box">
    <h2>系统登录</h2>
    <form th:action="@{/login}" method="post">
        <input type="text" name="username" placeholder="用户名" required />
        <input type="password" name="password" placeholder="密码" required />
        <button type="submit">登录</button>
    </form>
    <div class="error" th:if="${msg}" th:text="${msg}"></div>
</div>
</body>
</html>
EOF

# 12️⃣ 写入 admin/index.html
cat > "$PROJECT/src/main/resources/templates/admin/index.html" <<'EOF'
<!DOCTYPE html>
<html xmlns:th="http://www.thymeleaf.org">
<head>
    <meta charset="UTF-8">
    <title>Admin Dashboard</title>
    <style>
        body {font-family:Arial,Helvetica,sans-serif;background:#fafafa;margin:0;}
        .header {background:#1976d2;color:#fff;padding:15px;display:flex;justify-content:space-between;}
        .content {padding:20px;}
        a.logout {color:#fff;text-decoration:none;font-weight:bold;}
    </style>
</head>
<body>
<div class="header">
    <div>欢迎，<span th:text="${username}">User</span>！</div>
    <a class="logout" th:href="@{/logout}">退出登录</a>
</div>

<div class="content">
    <h2>后台管理首页</h2>
    <p>这里是受保护的页面，仅登录后可见。</p>
</div>
</body>
</html>
EOF

# 13️⃣ 打包为 zip
echo "正在压缩为 login-demo.zip ..."
zip -r "login-demo.zip" "$PROJECT" > /dev/null

# 14️⃣ 提示完成
echo "✅ 生成完毕！"
echo "生成的文件：$(pwd)/login-demo.zip"
echo "你可以直接把它下载到本地，然后解压后使用 IDEA (或其他 IDE) 打开项目。"
echo "-------------------------------------------"
echo "使用方式（示例）："
echo "  1. 解压后打开 IDEA，选择 \"Open\" -> 选择 login-demo 文件夹"
echo "  2. 确认 Maven 自动下载依赖"
echo "  3. 在 MySQL 上创建数据库："
echo "        CREATE DATABASE demo CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
echo "     并按需修改 src/main/resources/application.properties 中的用户名/密码"
echo "  4. 运行主类 com.example.demo.Application（右键 Run）"
echo "  5. 浏览器访问 http://localhost:8080，使用默认账号 admin / admin 登录"
echo ""
echo "祝你玩得开心 🎉"
