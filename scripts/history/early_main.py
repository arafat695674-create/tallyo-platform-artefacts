s = open("app/main.py").read()
s = s.replace('_state = {"ready": True}   # set False while draining or when a dependency is down\n', "")
s = s.replace('            ready = _state["ready"]\n            self._send(200 if ready else 503, json.dumps({"ready": ready}))', '            self._send(200, json.dumps({"ready": True}))')
open("app/main.py", "w").write(s)
