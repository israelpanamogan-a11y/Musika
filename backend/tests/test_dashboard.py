async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_dashboard_musician(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    rtoken = await _login(api, "rec@test.ph")
    gig = (await api.client.post("/api/v1/gigs", json={"title": "Gig", "budget": "4000"}, headers={"Authorization": f"Bearer {ctoken}"})).json()
    await api.client.post(f"/api/v1/gigs/{gig['id']}/applications", json={"message": "Hi"}, headers={"Authorization": f"Bearer {mtoken}"})
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]
    await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "hi"}, headers={"Authorization": f"Bearer {rtoken}"})

    r = await api.client.get("/api/v1/dashboard", headers={"Authorization": f"Bearer {mtoken}"})
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["role"] == "musician"
    assert body["applications_pending"] == 1
    assert body["invites_waiting"] == 1
    assert body["upcoming_booked_gigs"] == 0


async def test_dashboard_client(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    gig = (await api.client.post("/api/v1/gigs", json={"title": "Gig", "budget": "4000"}, headers={"Authorization": f"Bearer {ctoken}"})).json()
    await api.client.post(f"/api/v1/gigs/{gig['id']}/applications", json={"message": "Hi"}, headers={"Authorization": f"Bearer {mtoken}"})

    r = await api.client.get("/api/v1/dashboard", headers={"Authorization": f"Bearer {ctoken}"})
    assert r.status_code == 200
    assert r.json()["role"] == "client"
    assert r.json()["gigs_open"] == 1
    assert r.json()["applicants_awaiting_decision"] == 1


async def test_dashboard_recruiter_and_auth_required(api):
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    await _signup(api, "m@test.ph")
    rtoken = await _login(api, "rec@test.ph")
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]
    await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "hi"}, headers={"Authorization": f"Bearer {rtoken}"})

    r = await api.client.get("/api/v1/dashboard", headers={"Authorization": f"Bearer {rtoken}"})
    assert r.status_code == 200
    assert r.json()["role"] == "recruiter"
    assert r.json()["invites_sent"] == 1
    assert r.json()["invites_pending"] == 1

    anon = await api.client.get("/api/v1/dashboard")
    assert anon.status_code == 401


async def test_dashboard_recruiter_cannot_post_standard_gigs(api):
    """Recruiters use placements/bulk search; client venues own gig posts."""
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    rtoken = await _login(api, "rec@test.ph")
    auth_r = {"Authorization": f"Bearer {rtoken}"}

    r = await api.client.post(
        "/api/v1/gigs",
        json={"title": "Session gig", "budget": "8000"},
        headers=auth_r,
    )
    assert r.status_code == 403, r.text

    r = await api.client.get("/api/v1/dashboard", headers=auth_r)
    assert r.status_code == 200, r.text
    assert r.json()["role"] == "recruiter"
    assert r.json()["gigs_total"] == 0
