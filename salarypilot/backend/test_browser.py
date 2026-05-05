import asyncio
from playwright.async_api import async_playwright

async def main():
    async with async_playwright() as p:
        browser = await p.chromium.launch()
        page = await browser.new_page()
        
        # Log console messages
        page.on("console", lambda msg: print(f"Browser console: {msg.type} {msg.text}"))
        
        # Accept dialogs (the confirm box for deletion)
        page.on("dialog", lambda dialog: asyncio.create_task(dialog.accept()))
        
        print("Navigating to login...")
        await page.goto("http://localhost:8000/admin-dashboard/login/")
        
        print("Logging in...")
        await page.fill("input[name='username']", "admin")
        await page.fill("input[name='password']", "admin")
        await page.click("button[type='submit']")
        
        print("Waiting for dashboard...")
        await page.wait_for_selector("#page-dashboard.active")
        
        print("Clicking lessons tab...")
        await page.click("a[data-page='lessons']")
        await page.wait_for_selector("#lessons-tbody tr")
        
        print("Clicking delete on first lesson...")
        # Get count before
        count_before = await page.locator("#lessons-tbody tr").count()
        print(f"Lessons before: {count_before}")
        
        # Click delete button on the first row
        await page.locator("#lessons-tbody tr").first.locator("button.btn-danger").click()
        
        # Wait a bit
        await page.wait_for_timeout(2000)
        
        count_after = await page.locator("#lessons-tbody tr").count()
        print(f"Lessons after: {count_after}")
        
        await browser.close()

asyncio.run(main())
