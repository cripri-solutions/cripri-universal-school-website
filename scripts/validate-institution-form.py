from pathlib import Path
import re
import sys

page = Path("school-registration.html").read_text(encoding="utf-8")
required_types = {
    "school", "college", "university", "tvet", "training_centre",
    "hospital", "church", "mosque", "ngo", "company", "association",
    "cooperative", "government", "union", "other",
}
options = set(re.findall(r'<option\\s+value="([^"]+)"', page))
missing = sorted(required_types - options)
checks = {
    "Other institution description field": 'id="other_institution_type"' in page,
    "Institution type submitted": re.search(r"institution_type\\s*:", page) is not None,
    "Applications use school_applications": "school_applications" in page,
    "Other description is included in submission": "other_institution_type" in page[page.find("const application"):],
    "Publishable key only": "sb_publishable_" in page or "SUPABASE_KEY" in page,
    "No service-role key in browser page": "service_role" not in page.lower() and "sb_secret_" not in page,
    "Country/email/phone/address length limits": all(x in page for x in ['maxlength="100"', 'maxlength="254"', 'maxlength="40"', 'maxlength="500"']),
}
if missing:
    print("Missing institution types:", ", ".join(missing))
    sys.exit(1)
failed = [name for name, ok in checks.items() if not ok]
for name, ok in checks.items():
    print(("PASS" if ok else "FAIL") + ": " + name)
if failed:
    sys.exit(1)
print("Universal institution registration contract passed.")
