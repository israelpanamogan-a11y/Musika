import uuid


async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def _make_gig(api, token, title="Friday Acoustic"):
    genre = "EDM" if "DJ" in title else "Acoustic"
    r = await api.client.post("/api/v1/gigs", json={"title": title, "genre_needed": genre, "location": "Makati", "date": "2026-11-20", "budget": "5000", "description": "Two-hour set"}, headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 201, r.text
    return r.json()


async def test_gig_board_public_and_filters(api):
    await _signup(api, "c@test.ph", role="client", name="Sunset Bar")
    token = await _login(api, "c@test.ph")
    await _make_gig(api, token, "Friday Acoustic")
    await _make_gig(api, token, "DJ Night EDM")

    r = await api.client.get("/api/v1/gigs")
    assert r.status_code == 200, r.text
    assert r.json()["total"] == 2
    r = await api.client.get("/api/v1/gigs", params={"q": "acoustic"})
    assert r.json()["total"] == 1
    r = await api.client.get("/api/v1/gigs", params={"min_budget": "6000"})
    assert r.json()["total"] == 0
    r = await api.client.get("/api/v1/gigs", params={"status": "open"})
    assert r.json()["total"] == 2
    r = await api.client.get("/api/v1/gigs", params={"sort": "budget", "limit": "1"})
    assert r.json()["total"] == 2
    assert len(r.json()["items"]) == 1


async def test_gig_detail_public_and_404(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    token = await _login(api, "c@test.ph")
    gig = await _make_gig(api, token)
    r = await api.client.get(f"/api/v1/gigs/{gig['id']}")
    assert r.status_code == 200, r.text
    assert r.json()["title"] == "Friday Acoustic"
    assert r.json()["applicant_count"] == 0
    assert r.json()["client_name"] == "Bar"
    nf = await api.client.get(f"/api/v1/gigs/{uuid.uuid4()}")
    assert nf.status_code == 404


async def test_create_gig_happy_and_forbidden(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    token = await _login(api, "c@test.ph")
    gig = await _make_gig(api, token)
    assert gig["status"] == "open"
    await _signup(api, "m@test.ph")
    mtoken = await _login(api, "m@test.ph")
    f = await api.client.post("/api/v1/gigs", json={"title": "X"}, headers={"Authorization": f"Bearer {mtoken}"})
    assert f.status_code == 403
    await _signup(api, "r@test.ph", role="recruiter", name="Label")
    rtoken = await _login(api, "r@test.ph")
    rf = await api.client.post(
        "/api/v1/gigs",
        json={"title": "Recruiter standard gig"},
        headers={"Authorization": f"Bearer {rtoken}"},
    )
    assert rf.status_code == 403
    anon = await api.client.post("/api/v1/gigs", json={"title": "X"})
    assert anon.status_code == 401


async def test_update_gig_only_owner_and_only_open(api):
    await _signup(api, "c1@test.ph", role="client", name="Bar One")
    await _signup(api, "c2@test.ph", role="client", name="Bar Two")
    t1 = await _login(api, "c1@test.ph")
    t2 = await _login(api, "c2@test.ph")
    gig = await _make_gig(api, t1)

    r = await api.client.put(f"/api/v1/gigs/{gig['id']}", json={"title": "Updated Title", "budget": "6000"}, headers={"Authorization": f"Bearer {t1}"})
    assert r.status_code == 200, r.text
    assert r.json()["title"] == "Updated Title"

    f = await api.client.put(f"/api/v1/gigs/{gig['id']}", json={"title": "Hijack"}, headers={"Authorization": f"Bearer {t2}"})
    assert f.status_code == 403

    # After booking, edit should be blocked; use cancel/complete flow later via applications,
    # but here verify cancel makes it non-editable
    c = await api.client.post(f"/api/v1/gigs/{gig['id']}/cancel", headers={"Authorization": f"Bearer {t1}"})
    assert c.status_code == 200
    f2 = await api.client.put(f"/api/v1/gigs/{gig['id']}", json={"title": "Nope"}, headers={"Authorization": f"Bearer {t1}"})
    assert f2.status_code == 409


async def test_cancel_gig_rejects_pending_and_forbidden(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    await _signup(api, "m2@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    m2token = await _login(api, "m2@test.ph")
    gig = await _make_gig(api, ctoken)
    for tok in (mtoken, m2token):
        r = await api.client.post(f"/api/v1/gigs/{gig['id']}/applications", json={"message": "Hi"}, headers={"Authorization": f"Bearer {tok}"})
        assert r.status_code == 201, r.text
    r = await api.client.post(f"/api/v1/gigs/{gig['id']}/cancel", headers={"Authorization": f"Bearer {ctoken}"})
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "cancelled"
    # pending applications are rejected
    lst = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {ctoken}"})
    assert lst.status_code == 200
    assert all(a["status"] == "rejected" for a in lst.json()["items"])
    # non-owner cannot cancel
    gig2 = await _make_gig(api, ctoken, "Second Gig")
    f = await api.client.post(f"/api/v1/gigs/{gig2['id']}/cancel", headers={"Authorization": f"Bearer {m2token}"})
    assert f.status_code == 403


async def test_complete_only_booked(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    ctoken = await _login(api, "c@test.ph")
    gig = await _make_gig(api, ctoken)
    f = await api.client.post(f"/api/v1/gigs/{gig['id']}/complete", headers={"Authorization": f"Bearer {ctoken}"})
    assert f.status_code == 409
