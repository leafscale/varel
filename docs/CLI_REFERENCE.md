# Varel CLI Reference

The Varel CLI provides commands for scaffolding, database migrations, and user management.

## Table of Contents

- [Installation](#installation)
- [Commands](#commands)
  - [Scaffolding](#scaffolding)
  - [Database](#database)
  - [User Management](#user-management)
- [Examples](#examples)

---

## Installation

The Varel CLI is included with the framework. No separate installation required.

```bash
# Clone the repository
git clone https://github.com/ctusa/varel.git
cd varel

# The CLI is in src/cli/main.v
```

---

## Commands

### Scaffolding

#### Generate Scaffold

Generate a complete CRUD resource (controller, model, views, migrations, tests):

```bash
v run src/cli/main.v generate scaffold <ResourceName> <field>:<type> [<field>:<type> ...]
```

**Supported field types:**
- `string` - VARCHAR(255)
- `text` - TEXT
- `int` - INTEGER
- `i64` - BIGINT
- `f64` - DOUBLE PRECISION
- `bool` - BOOLEAN
- `timestamp` - TIMESTAMP

**Example:**

```bash
v run src/cli/main.v generate scaffold Product name:string price:f64 description:text stock:int
```

**Generates:**
- `controllers/products.v` - Full CRUD controller
- `models/product.v` - Model with database operations
- `views/products/index.html` - List view
- `views/products/show.html` - Detail view
- `views/products/new.html` - Create form
- `views/products/edit.html` - Edit form
- `db/migrations/YYYYMMDDHHMMSS_create_products.up.sql` - Migration (up)
- `db/migrations/YYYYMMDDHHMMSS_create_products.down.sql` - Migration (down)
- `tests/controllers/products_test.v` - Controller tests

#### Generate Migration

Generate a database migration:

```bash
v run src/cli/main.v generate migration <migration_name>
```

**Example:**

```bash
v run src/cli/main.v generate migration add_email_to_users
```

**Generates:**
- `db/migrations/YYYYMMDDHHMMSS_add_email_to_users.up.sql`
- `db/migrations/YYYYMMDDHHMMSS_add_email_to_users.down.sql`

---

### Database

#### Migrate

Run pending database migrations:

```bash
v run src/cli/main.v db migrate
```

**Output:**

```
Running migrations...
  ✓ 20250113120000_create_users.up.sql
  ✓ 20250113120100_create_products.up.sql
Migrations complete.
```

#### Rollback

Rollback the last migration:

```bash
v run src/cli/main.v db rollback
```

**Output:**

```
Rolling back last migration...
  ✓ 20250113120100_create_products.down.sql
Rollback complete.
```

#### Status

Show migration status:

```bash
v run src/cli/main.v db status
```

**Output:**

```
Migration Status:
  [x] 20250113120000_create_users.up.sql
  [x] 20250113120100_create_products.up.sql
  [ ] 20250113120200_add_email_to_users.up.sql

Pending migrations: 1
```

---

### User Management

#### Create User

Create a new user:

```bash
v run src/cli/main.v user create <username> <password>
```

**Example:**

```bash
v run src/cli/main.v user create admin admin123
```

**Output:**

```
User created successfully:
  Username: admin
  Password hash: $2a$12$...
```

---

## Examples

### Complete Workflow: Creating a Blog

#### 1. Generate scaffold for posts

```bash
v run src/cli/main.v generate scaffold Post title:string body:text published:bool
```

#### 2. Run migrations

```bash
v run src/cli/main.v db migrate
```

#### 3. Create admin user

```bash
v run src/cli/main.v user create admin secure_password
```

#### 4. Add authentication to your app

```v
// main.v
fn main() {
    mut web_app := app.new('My Blog')

    // Add session and auth middleware
    web_app.use(middleware.session(session_config))
    web_app.use(middleware.auth())

    // Public routes
    web_app.get('/', index)!
    web_app.get('/posts/:id', show_post)!

    // Admin routes (require auth)
    admin := web_app.group('/admin')
    admin.use(middleware.auth_required())
    admin.get('/posts', admin_posts)!
    admin.get('/posts/new', new_post_form)!
    admin.post('/posts', create_post)!

    web_app.listen(':8080')
}
```

---

### Custom Migration Example

#### 1. Generate migration

```bash
v run src/cli/main.v generate migration add_slug_to_posts
```

#### 2. Edit migration files

**db/migrations/YYYYMMDDHHMMSS_add_slug_to_posts.up.sql:**

```sql
ALTER TABLE posts ADD COLUMN slug VARCHAR(255) UNIQUE;
CREATE INDEX idx_posts_slug ON posts(slug);
```

**db/migrations/YYYYMMDDHHMMSS_add_slug_to_posts.down.sql:**

```sql
DROP INDEX IF EXISTS idx_posts_slug;
ALTER TABLE posts DROP COLUMN slug;
```

#### 3. Run migration

```bash
v run src/cli/main.v db migrate
```

---

## Configuration

### Database Connection

Set database configuration via environment variables or `config/database.toml`:

**Environment variables:**

```bash
export DB_HOST=localhost
export DB_PORT=5432
export DB_NAME=varel_app
export DB_USER=postgres
export DB_PASSWORD=your_password
```

**config/database.toml:**

```toml
[database]
host = "localhost"
port = 5432
database = "varel_app"
user = "postgres"
password = "your_password"

[pool]
min_connections = 2
max_connections = 10
```

---

## Tips & Best Practices

### Scaffolding

1. **Use descriptive names**: `Product`, `BlogPost`, `UserProfile`
2. **Keep fields simple**: Add complex fields via migrations later
3. **Review generated code**: Customize templates, add validation

### Migrations

1. **Always test migrations**: Run on development database first
2. **Write down migrations**: Ensure they're reversible
3. **Use transactions**: PostgreSQL wraps DDL in transactions automatically
4. **Never edit applied migrations**: Create new migrations instead

### User Management

1. **Use strong passwords**: Minimum 12 characters
2. **Store passwords securely**: CLI uses bcrypt hashing
3. **Limit admin accounts**: Create only what you need
4. **Rotate credentials**: Change passwords regularly

---

## Troubleshooting

### Migration fails

**Problem:** Migration fails with SQL error

**Solution:**
1. Check the SQL syntax in the migration file
2. Ensure database user has necessary permissions
3. Roll back and fix the migration
4. Re-run the migration

### Cannot connect to database

**Problem:** CLI can't connect to PostgreSQL

**Solution:**
1. Verify PostgreSQL is running: `systemctl status postgresql`
2. Check connection settings in `config/database.toml`
3. Test connection: `psql -h localhost -U postgres -d varel_app`
4. Verify credentials are correct

### Scaffold generates incorrect code

**Problem:** Generated code doesn't compile

**Solution:**
1. Check field types are supported (string, text, int, i64, f64, bool, timestamp)
2. Ensure resource name is singular and PascalCase (Product, not products)
3. Report issue if it's a bug

---

## Future Commands

These commands are planned for future releases:

- `varel new <project_name>` - Create new Varel application
- `varel generate controller <Name>` - Generate controller only
- `varel generate model <Name>` - Generate model only
- `varel server` - Development server with hot reload
- `varel routes` - List all registered routes
- `varel db seed` - Run database seeders
- `varel db reset` - Drop and recreate database

---

## See Also

- [Getting Started Guide](guides/01_getting_started.md)
- [Database Guide](guides/05_database.md)
- [Deployment Guide](guides/09_deployment.md)

---

## Getting Help

- **Documentation**: See `docs/guides/` for detailed guides
- **Examples**: Check `examples/` directory
- **Issues**: Report bugs at https://github.com/ctusa/varel/issues
- **Discord**: Join the V language Discord for support
