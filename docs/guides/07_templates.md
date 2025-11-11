# Working with Templates in Varel

This guide covers best practices for working with VeeMarker templates in Varel applications.

## Table of Contents

1. [Template Structure](#template-structure)
2. [Base Layout Pattern](#base-layout-pattern)
3. [Template Best Practices](#template-best-practices)
4. [Common Mistakes](#common-mistakes)
5. [Template Helpers](#template-helpers)
6. [Advanced Topics](#advanced-topics)

---

## Template Structure

Varel uses VeeMarker, a FreeMarker-compatible template engine, for rendering views. Templates are organized in the `views/` directory:

```
views/
├── layouts/
│   └── base.vtpl          # Base layout with HTML structure
├── home/
│   └── index.vtpl         # Home page content
├── products/
│   ├── index.vtpl         # Product list
│   ├── show.vtpl          # Product detail
│   ├── new.vtpl           # Create form
│   └── edit.vtpl          # Edit form
└── shared/
    ├── header.vtpl        # Shared header component
    └── footer.vtpl        # Shared footer component
```

---

## Base Layout Pattern

### How Layouts Work

Varel uses a **base layout wrapper** system. When you call `ctx.render()`, your template content is automatically wrapped in the base layout located at `views/layouts/base.vtpl`.

**Base Layout (`views/layouts/base.vtpl`):**
```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>${title!app_name}</title>
    <style>
        /* Global styles */
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            margin: 0;
            padding: 0;
        }
    </style>
</head>
<body>
    <#include "shared/header.vtpl">

    <main>
        ${content}  <!-- Your template content goes here -->
    </main>

    <#include "shared/footer.vtpl">
</body>
</html>
```

**Your Template (`views/products/index.vtpl`):**
```html
<!-- ✅ CORRECT: Content only, no HTML wrapper -->
<style>
    .product-list {
        display: grid;
        grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
        gap: 20px;
        padding: 20px;
    }
</style>

<div class="product-list">
    <h1>Products</h1>

    <#list products as product>
        <div class="product-card">
            <h2>${product.name}</h2>
            <p>${product.price?string("$0.00")}</p>
        </div>
    </#list>
</div>
```

### Rendering from Controller

```v
pub fn (c ProductsController) index(mut ctx http.Context) http.Response {
    products := get_products(mut ctx.db)!

    return ctx.render('products/index.vtpl', {
        'title': 'Products'
        'products': products
    })
}
```

**Result:** The `products/index.vtpl` content is inserted into `${content}` of the base layout.

---

## Template Best Practices

### ✅ DO: Use Content-Only Templates

Templates should contain **only the content** that varies between pages, not complete HTML documents.

**Good Example:**
```html
<!-- views/products/show.vtpl -->
<style>
    .product-details {
        max-width: 800px;
        margin: 0 auto;
        padding: 20px;
    }
</style>

<div class="product-details">
    <h1>${product.name}</h1>
    <p class="price">${product.price?string("$0.00")}</p>
    <p>${product.description}</p>
</div>
```

### ❌ DON'T: Include Complete HTML Structure

Do **not** include `<!DOCTYPE>`, `<html>`, `<head>`, or `<body>` tags in your templates. The base layout provides these.

**Bad Example:**
```html
<!-- ❌ WRONG: This creates nested HTML -->
<!DOCTYPE html>
<html>
<head>
    <title>Product Details</title>
    <style>
        /* styles */
    </style>
</head>
<body>
    <h1>${product.name}</h1>
    <p>${product.description}</p>
</body>
</html>
```

**Why This is Bad:**
When `ctx.render()` wraps this in the base layout, you get:
```html
<!DOCTYPE html>
<html>  <!-- From base layout -->
<head>  <!-- From base layout -->
    ...
</head>
<body>  <!-- From base layout -->
    <main>
        <!DOCTYPE html>  <!-- ❌ Nested! -->
        <html>           <!-- ❌ Nested! -->
        <head>           <!-- ❌ Nested! -->
            ...
```

This breaks the layout and causes rendering issues!

---

## Common Mistakes

### 1. Nested HTML Documents

**Problem:** Including complete HTML structure in templates creates nested documents.

**Symptom:** Broken layout, CSS not applying, strange rendering issues.

**Solution:** Remove HTML wrapper, keep only content:

```html
<!-- Before (broken) -->
<!DOCTYPE html>
<html>
<head><title>Login</title></head>
<body>
    <form>...</form>
</body>
</html>

<!-- After (fixed) -->
<style>
    .login-form { /* styles */ }
</style>

<div class="login-form">
    <form>...</form>
</div>
```

### 2. Forgetting Style Tags

**Problem:** CSS written without `<style>` tags.

**Solution:** Wrap CSS in `<style>` tags at the top of your template:

```html
<!-- ✅ Correct -->
<style>
    .my-component {
        background: white;
        padding: 20px;
    }
</style>

<div class="my-component">
    Content here
</div>
```

### 3. Hardcoded Page Titles

**Problem:** Title only set in base layout, not customized per page.

**Solution:** Pass `title` in template data:

```v
// Controller
return ctx.render('products/show.vtpl', {
    'title': 'Product: ${product.name}'  // ✅ Custom title
    'product': product
})
```

---

## Template Helpers

### Rendering Simple Data

Use `ctx.render()` for simple string maps:

```v
return ctx.render('home/index.vtpl', {
    'title': 'Home'
    'message': 'Welcome!'
    'count': '42'
})
```

### Rendering Complex Data

Use `ctx.render_data()` for complex types (arrays, structs):

```v
import leafscale.veemarker as vm

// Convert structs to vm.Any maps
mut task_maps := []vm.Any{}
for task in tasks {
    mut task_map := map[string]vm.Any{}
    task_map['id'] = vm.Any(task.id)
    task_map['title'] = vm.Any(task.title)
    task_map['completed'] = vm.Any(task.completed)
    task_maps << vm.Any(task_map)
}

return ctx.render_data('tasks/index.vtpl', {
    'page_title': vm.Any('My Tasks')
    'tasks': vm.Any(task_maps)
})
```

### URL Helpers

Varel provides helper functions for generating URLs:

```v
// In templates
<a href="${url_for('/products/' + product.id)}">View</a>
<img src="${asset_path('images/logo.png')}">
<link rel="canonical" href="${full_url('/products/' + product.id)}">
```

---

## Advanced Topics

### Custom Layouts

You can create page-specific layouts:

```v
// Use a different layout
return ctx.render_with_layout('admin/dashboard.vtpl', 'layouts/admin.vtpl', {
    'title': 'Admin Dashboard'
})
```

### Partials and Components

Extract reusable components:

```html
<!-- views/shared/product_card.vtpl -->
<div class="product-card">
    <h3>${product.name}</h3>
    <p>${product.price?string("$0.00")}</p>
</div>

<!-- views/products/index.vtpl -->
<div class="products">
    <#list products as product>
        <#include "shared/product_card.vtpl">
    </#list>
</div>
```

### Conditional Rendering

```html
<#if user?has_content>
    <p>Welcome, ${user.username}!</p>

    <#if user.is_admin>
        <a href="/admin">Admin Panel</a>
    </#if>
<#else>
    <a href="/login">Login</a>
</#if>
```

### Loops and Lists

```html
<#if products?has_content>
    <ul>
        <#list products as product>
            <li>
                ${product.name} - ${product.price?string("$0.00")}
                <#if product.in_stock>
                    <span class="badge">In Stock</span>
                </#if>
            </li>
        </#list>
    </ul>
<#else>
    <p>No products found.</p>
</#if>
```

---

## Summary

**Key Takeaways:**

1. ✅ **Use content-only templates** - no `<!DOCTYPE>`, `<html>`, `<head>`, or `<body>`
2. ✅ **Base layout provides HTML structure** - your content goes in `${content}`
3. ✅ **Include `<style>` tags** for component-specific CSS
4. ✅ **Pass custom titles** via template data
5. ✅ **Use `ctx.render_data()`** for complex data structures

**Common Pattern:**
```html
<!-- Your template: views/products/show.vtpl -->
<style>
    /* Component-specific styles */
</style>

<div class="container">
    <!-- Your content here -->
</div>
```

```v
// Your controller
pub fn (c ProductsController) show(mut ctx http.Context) http.Response {
    product := get_product(ctx.param('id').int())!

    return ctx.render('products/show.vtpl', {
        'title': 'Product: ${product.name}'
        'product': product
    })
}
```

**Result:** Clean, maintainable templates that work seamlessly with Varel's layout system!
