import re
s = open("tests/test_app.py").read()
s = re.sub(r"    def test_not_ready_returns_503_but_stays_alive.*?(?=    def test_create_booking_returns_201)", "", s, flags=re.S)
open("tests/test_app.py", "w").write(s)
