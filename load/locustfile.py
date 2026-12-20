"""Locust load test: simulates library users.

Headless example (3 minutes, 50 users):
  locust -f load/locustfile.py --headless -u 50 -r 10 -t 3m --host http://localhost:5000 --csv results/after_50
"""
import random

from locust import HttpUser, between, task


class LibraryUser(HttpUser):
    wait_time = between(0.5, 2)      # "think time" between actions

    @task(5)
    def browse_books(self):
        self.client.get("/", name="GET / (books)")

    @task(2)
    def view_borrows(self):
        self.client.get("/borrows", name="GET /borrows")

    @task(1)
    def borrow_book(self):
        # quantity 1 of a random book; some will run out of copies (409), which is expected
        with self.client.post("/borrow", name="POST /borrow", allow_redirects=False, catch_response=True,
                              data={"book_id": random.randint(1, 5), "member": "locust", "quantity": 1}) as r:
            if r.status_code in (302, 409):
                r.success()

    @task(3)
    def cpu_heavy(self):
        self.client.get("/stress", name="GET /stress (cpu)")
