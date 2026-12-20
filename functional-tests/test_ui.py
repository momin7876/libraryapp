"""Selenium functional tests: they drive a real Chrome browser against the running app."""
import uuid

from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import Select, WebDriverWait


def borrow(driver, base_url, book_id, member, quantity):
    driver.get(base_url + "/")
    Select(driver.find_element(By.ID, "book")).select_by_value(str(book_id))
    driver.find_element(By.ID, "member").send_keys(member)
    qty = driver.find_element(By.ID, "quantity")
    qty.clear()
    qty.send_keys(str(quantity))
    driver.find_element(By.ID, "submit").click()


def copies_of(driver, base_url, book_id):
    driver.get(base_url + "/")
    return int(driver.find_element(By.ID, f"copies-{book_id}").text)


def test_home_page_shows_books(driver, base_url):
    driver.get(base_url + "/")
    assert "Books" in driver.find_element(By.ID, "page-title").text
    assert len(driver.find_elements(By.CSS_SELECTOR, "tr.book-row")) >= 3


def test_navigation_between_pages(driver, base_url):
    driver.get(base_url + "/")
    driver.find_element(By.ID, "nav-borrows").click()
    WebDriverWait(driver, 10).until(EC.text_to_be_present_in_element((By.ID, "page-title"), "Borrows"))
    driver.find_element(By.ID, "nav-books").click()
    WebDriverWait(driver, 10).until(EC.text_to_be_present_in_element((By.ID, "page-title"), "Books"))


def test_borrow_workflow(driver, base_url):
    member = f"Selenium {uuid.uuid4().hex[:6]}"
    borrow(driver, base_url, book_id=1, member=member, quantity=1)
    WebDriverWait(driver, 10).until(EC.presence_of_element_located((By.ID, "success")))
    members = [e.text for e in driver.find_elements(By.CSS_SELECTOR, "td.member")]
    assert member in members


def test_borrow_reduces_copies(driver, base_url):
    before = copies_of(driver, base_url, 4)
    borrow(driver, base_url, book_id=4, member="Stock Check", quantity=1)
    WebDriverWait(driver, 10).until(EC.presence_of_element_located((By.ID, "success")))
    assert copies_of(driver, base_url, 4) == before - 1


def test_borrowing_too_many_shows_error(driver, base_url):
    # Book 5 has only 2 copies; borrow 3 to force an error
    borrow(driver, base_url, book_id=5, member="Greedy Reader", quantity=3)
    error = WebDriverWait(driver, 10).until(EC.presence_of_element_located((By.ID, "error")))
    assert "not enough copies" in error.text


def test_version_shown_in_footer(driver, base_url):
    driver.get(base_url + "/")
    assert "LibraryApp v99" in driver.find_element(By.ID, "version").text
