"""Demo seed: python -m app.seed [--force]

Creates realistic Philippine demo data: 8 musicians, 2 clients, 2 recruiters,
1 admin, 6 gigs, applications, invites, reviews and 3 recruitment placements.
All passwords: password123
"""
import argparse
import asyncio
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal

from sqlalchemy import delete, func, select

from app.core.bulk_search import ensure_bulk_packages
from app.core.membership import ensure_membership_plans
from app.core.monetization import default_config
from app.core.recruitment import opportunity_key
from app.core.security import hash_password
from app.db.session import SessionMaker
from app.models import (
    Application,
    Gig,
    Invite,
    MembershipPayment,
    MonetizationConfig,
    MusicianProfile,
    RecruitmentFeeTransaction,
    RecruitmentPlacement,
    RecruitmentPlacementAudit,
    Review,
    User,
    UserMembership,
    VenueMembership,
)

TODAY = date.today()

MUSICIANS: list[tuple[str, str, str, list[str], int, bool, str]] = [
    ("Luna Acoustic", "luna@musika.ph", "Manila", ["Acoustic", "Pop"], 3000, True,
     "Acoustic covers and original OPM pop. Cafes, weddings and events."),
    ("DJ Kiko Beats", "kiko@musika.ph", "Cebu", ["EDM", "Hip-hop"], 4500, True,
     "Club DJ and promoter. Open format: hip-hop, house, mashups."),
    ("Marco Mendoza", "marco@musika.ph", "Quezon City", ["Guitar", "Acoustic"], 2800, False,
     "Session guitarist - classical and fingerstyle. Studio and live."),
    ("Aria Santos", "aria@musika.ph", "Cebu", ["Vocalist", "Pop", "R&B"], 5000, True,
     "Powerhouse session vocalist. Recording, jingles and live bands."),
    ("The Manila Strings", "manilastrings@musika.ph", "Manila", ["Band", "Classical"], 6000, True,
     "Four-piece string ensemble for weddings and corporate shows."),
    ("Beatbox Ben", "ben@musika.ph", "Davao", ["Beatbox", "Hip-hop"], 2000, False,
     "Two-time Davao beatbox champ. Loops and live percussion."),
    ("DJ Cebuana Cheche", "cheche@musika.ph", "Cagayan de Oro", ["EDM", "House"], 3800, True,
     "Open-format DJ. House nights and bar gigs."),
    ("Remix Rey", "rey@musika.ph", "Davao", ["Producer", "Hip-hop"], 5500, True,
     "Producer and mixer. OPM, rap collabs and mastering."),
]
CLIENTS: list[tuple[str, str, str]] = [
    ("Sunset Bar", "sunset@bar.ph", "Makati"),
    ("Cebu Beats Club", "club@cebubeats.ph", "Cebu"),
]
RECRUITERS: list[tuple[str, str, str]] = [
    ("Star Label PH", "star@label.ph", "Quezon City"),
    ("OPM Records", "opm@records.ph", "Quezon City"),
]
ADMINS: list[tuple[str, str, str]] = [
    ("Musika Admin", "admin@musika.ph", "Manila"),
]

# Talent-search fields are real stored profile data, used by the advanced
# filters. Values are not generated at search time.
TALENT_DETAILS: dict[str, dict] = {
    "luna@musika.ph": {
        "primary_role": "Vocalist", "experience_level": "Professional",
        "years_experience": 6, "availability_status": "available",
        "performance_type": "Solo", "province": "Metro Manila", "region": "NCR",
        "skills": ["Acoustic guitar", "Harmony", "Stage presence"],
        "qualifications": "Regular acoustic sets across Metro Manila cafes and events.",
        "open_to_opportunities": True,
    },
    "kiko@musika.ph": {
        "primary_role": "DJ", "experience_level": "Professional",
        "years_experience": 8, "availability_status": "available",
        "performance_type": "Solo", "province": "Cebu", "region": "Central Visayas",
        "skills": ["Open format", "Turntablism", "Crowd control"],
        "qualifications": "Club residencies and corporate events.",
        "open_to_opportunities": True,
    },
    "marco@musika.ph": {
        "primary_role": "Guitarist", "experience_level": "Professional",
        "years_experience": 10, "availability_status": "booked",
        "performance_type": "Session musician", "province": "Metro Manila", "region": "NCR",
        "skills": ["Fingerstyle", "Classical", "Session work"],
        "qualifications": "Studio and live session guitarist.",
        "open_to_opportunities": True,
    },
    "aria@musika.ph": {
        "primary_role": "Vocalist", "experience_level": "Professional",
        "years_experience": 7, "availability_status": "available",
        "performance_type": "Solo", "province": "Cebu", "region": "Central Visayas",
        "skills": ["Session vocals", "Jingles", "Live band"],
        "qualifications": "Recording and live vocalist for pop and R&B projects.",
        "open_to_opportunities": True,
    },
    "manilastrings@musika.ph": {
        "primary_role": "Band", "experience_level": "Professional",
        "years_experience": 12, "availability_status": "available",
        "performance_type": "Band", "province": "Metro Manila", "region": "NCR",
        "skills": ["String ensemble", "Weddings", "Corporate shows"],
        "qualifications": "Four-piece string ensemble with formal training.",
        "open_to_opportunities": True,
    },
    "ben@musika.ph": {
        "primary_role": "Beatboxer", "experience_level": "Intermediate",
        "years_experience": 5, "availability_status": "booked",
        "performance_type": "Solo", "province": "Davao del Sur", "region": "Davao Region",
        "skills": ["Beatbox", "Live looping", "Percussion"],
        "qualifications": "Two-time Davao beatbox champion.",
        "open_to_opportunities": True,
    },
    "cheche@musika.ph": {
        "primary_role": "DJ", "experience_level": "Professional",
        "years_experience": 6, "availability_status": "available",
        "performance_type": "Solo", "province": "Misamis Oriental", "region": "Northern Mindanao",
        "skills": ["House", "Open format", "Bar nights"],
        "qualifications": "Open-format DJ for club and bar events.",
        "open_to_opportunities": True,
    },
    "rey@musika.ph": {
        "primary_role": "Producer", "experience_level": "Professional",
        "years_experience": 9, "availability_status": "available",
        "performance_type": "Session musician", "province": "Davao del Sur", "region": "Davao Region",
        "skills": ["Production", "Mixing", "Mastering"],
        "qualifications": "Producer and mixer for OPM and hip-hop releases.",
        "open_to_opportunities": True,
    },
}


def _clear_uploads() -> None:
    """Delete every uploaded profile photo (used when reseeding)."""
    import shutil

    from app.core.uploads import photos_root

    root = photos_root()
    if not root.is_dir():
        return
    for item in root.iterdir():
        try:
            if item.is_dir():
                shutil.rmtree(item, ignore_errors=True)
            else:
                item.unlink()
        except OSError:
            pass


async def seed(force: bool) -> None:
    async with SessionMaker() as db:
        count = (await db.execute(select(func.count()).select_from(User))).scalar_one()
        if count and not force:
            print("Seed skipped: users already exist (use --force to reset).")
            return

        if count:
            await db.execute(delete(MembershipPayment))
            await db.execute(delete(UserMembership))
            await db.execute(delete(RecruitmentPlacementAudit))
            await db.execute(delete(RecruitmentFeeTransaction))
            await db.execute(delete(RecruitmentPlacement))
            await db.execute(delete(Review))
            await db.execute(delete(Invite))
            await db.execute(delete(Application))
            await db.execute(delete(Gig))
            await db.execute(delete(MusicianProfile))
            await db.execute(delete(VenueMembership))
            await db.execute(delete(MonetizationConfig))
            await db.execute(delete(User))
            await db.commit()
            # The accounts are being replaced, so their user ids change and
            # any uploaded photo would be left behind with nothing pointing
            # at it. Clear the folder too, so a reseed does not quietly fill
            # the disk with orphaned images.
            _clear_uploads()

        await ensure_bulk_packages(db)
        await ensure_membership_plans(db)

        password_hash = hash_password("password123")
        people: dict[str, User] = {}

        for name, email, location, *_rest in MUSICIANS:
            people[email] = User(
                role="musician", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        for name, email, location in CLIENTS:
            people[email] = User(
                role="client", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        for name, email, location in RECRUITERS:
            people[email] = User(
                role="recruiter", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        for name, email, location in ADMINS:
            people[email] = User(
                role="admin", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        await db.flush()

        # Manual membership requests waiting for admin verification, one per
        # paid role, so the unified payment queue demonstrates every source.
        db.add_all(
            [
                MembershipPayment(
                    user_id=people["club@cebubeats.ph"].id,
                    plan_code="venue_pass",
                    amount=Decimal("299"),
                    payment_reference="DEMO-VP-1001",
                    status="pending",
                ),
                MembershipPayment(
                    user_id=people["luna@musika.ph"].id,
                    plan_code="musician_pro",
                    amount=Decimal("99"),
                    payment_reference="DEMO-MP-1001",
                    status="pending",
                ),
                MembershipPayment(
                    user_id=people["star@label.ph"].id,
                    plan_code="recruiter_pro",
                    amount=Decimal("799"),
                    payment_reference="DEMO-RP-1001",
                    status="pending",
                ),
            ]
        )

        # The demo starts in Phase 1: booking fees are off. Admins can turn
        # Phase 3 on from the monetization dashboard.
        db.add(default_config())

        # Sunset Bar demos the active Founding Venue Pass (unlimited posting).
        # Cebu Beats stays on the free tier (2 postings/month).
        membership_start = datetime.now(timezone.utc)
        db.add(
            VenueMembership(
                user_id=people["sunset@bar.ph"].id,
                started_at=membership_start,
                expires_at=membership_start + timedelta(days=30),
                renewal_count=0,
            )
        )

        for name, email, _loc, genres, rate, available, bio in MUSICIANS:
            details = TALENT_DETAILS.get(email, {})
            db.add(MusicianProfile(
                user_id=people[email].id,
                genres=genres,
                bio=bio,
                rate_min=Decimal(str(rate)),
                available=available,
                demo_link="https://youtube.com/@musika-demo",
                primary_role=details.get("primary_role", ""),
                experience_level=details.get("experience_level", ""),
                years_experience=details.get("years_experience", 0),
                availability_status=details.get(
                    "availability_status", "available" if available else "booked"
                ),
                performance_type=details.get("performance_type", ""),
                skills=details.get("skills", []),
                qualifications=details.get("qualifications", ""),
                province=details.get("province", ""),
                region=details.get("region", ""),
                open_to_opportunities=details.get("open_to_opportunities", True),
            ))

        def gig(client_email: str, title: str, genre: str, location: str,
                when: date, budget: int, description: str, status: str = "open") -> Gig:
            return Gig(
                client_id=people[client_email].id,
                title=title,
                genre_needed=genre,
                location=location,
                date=when,
                budget=Decimal(str(budget)),
                description=description,
                status=status,
            )

        gigs = {
            "g1": gig("sunset@bar.ph", "Friday Night Acoustic Set", "Acoustic", "Makati",
                      TODAY + timedelta(days=7), 5000, "Two-hour acoustic set, own guitar. PA provided."),
            "g2": gig("sunset@bar.ph", "Session Vocalist for Recording", "Pop", "Quezon City",
                      TODAY + timedelta(days=14), 8000, "Vocalist for a single demo. Studio time paid."),
            "g3": gig("sunset@bar.ph", "Wedding Reception Band", "Band", "Alabang",
                      TODAY + timedelta(days=21), 15000, "Four-piece band, three sets, soundcheck 3PM."),
            "g4": gig("club@cebubeats.ph", "Friday Beats DJ Night", "EDM", "Cebu",
                      TODAY + timedelta(days=10), 6000, "Headline DJ slot, guest list covered."),
            "g5": gig("club@cebubeats.ph", "Lounge Guitarist Weekends", "Guitar", "Cebu",
                      TODAY + timedelta(days=3), 4000, "Weekend lounge sets: smooth jazz and acoustic.", "booked"),
            "g6": gig("club@cebubeats.ph", "OPM EP Session - Producer", "Producer", "Cebu",
                      TODAY - timedelta(days=30), 12000, "Producing a five-track OPM EP.", "completed"),
        }
        # One of Cebu's two gigs belongs to last month, so the free dashboard
        # demonstrates "1 of 2 postings used this month".
        gigs["g5"].created_at = membership_start - timedelta(days=40)
        gigs["g6"].created_at = membership_start - timedelta(days=60)
        # Phase 1 has no booking fee. Record when each booking was confirmed
        # so the admin overview has a real monthly booking count.
        gigs["g5"].booked_at = membership_start - timedelta(days=1)
        gigs["g6"].booked_at = membership_start - timedelta(days=30)

        for row in gigs.values():
            db.add(row)
        await db.flush()

        applications = [
            Application(gig_id=gigs["g1"].id, musician_id=people["luna@musika.ph"].id,
                        message="Hi! I play acoustic sets weekly around Manila.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g1"].id, musician_id=people["aria@musika.ph"].id,
                        message="I can do acoustic-pop vocals with guitar backline.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g2"].id, musician_id=people["aria@musika.ph"].id,
                        message="Session vocals are my specialty.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g4"].id, musician_id=people["kiko@musika.ph"].id,
                        message="Booked Fridays all over Cebu, ready for Friday Beats.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g5"].id, musician_id=people["marco@musika.ph"].id,
                        message="Fingerstyle lounge sets available.", status="accepted"),
            Application(gig_id=gigs["g6"].id, musician_id=people["rey@musika.ph"].id,
                        message="Producer portfolio: three OPM EPs.", status="accepted"),
        ]
        invites = [
            Invite(recruiter_id=people["star@label.ph"].id, musician_id=people["luna@musika.ph"].id,
                   message="We want you for our label showcase in November."),
            Invite(recruiter_id=people["star@label.ph"].id, musician_id=people["aria@musika.ph"].id,
                   message="Audition invite: recording deal track."),
            Invite(recruiter_id=people["opm@records.ph"].id, musician_id=people["rey@musika.ph"].id,
                   message="Join our producer pool."),
            Invite(recruiter_id=people["sunset@bar.ph"].id, musician_id=people["marco@musika.ph"].id,
                   message="Monthly acoustic Fridays?"),
        ]
        reviews = [
            Review(to_user_id=people["marco@musika.ph"].id, from_user_id=people["club@cebubeats.ph"].id,
                   gig_id=gigs["g5"].id, rating=5,
                   comment="Smooth sets and easy to work with. Patrons loved him."),
            Review(to_user_id=people["rey@musika.ph"].id, from_user_id=people["club@cebubeats.ph"].id,
                   gig_id=gigs["g6"].id, rating=4,
                   comment="Great production instincts. Delivered ahead of schedule."),
        ]

        placements = [
            RecruitmentPlacement(
                recruiter_id=people["star@label.ph"].id,
                musician_id=people["luna@musika.ph"].id,
                client_id=people["sunset@bar.ph"].id,
                opportunity_key=opportunity_key("Label Showcase", TODAY + timedelta(days=14), "Vocalist"),
                project_name="Label Showcase",
                description="Two original tracks for a label showcase.",
                role_needed="Vocalist",
                location="Makati",
                performance_date=TODAY + timedelta(days=14),
                compensation=Decimal("5000"),
                requirements="Own mic; rehearsal included.",
                message="We want you for our label showcase.",
                fee_amount=Decimal("175"),
                fee_payer="recruiter",
                status="successful",
                payment_status="pending",
                musician_accepted_at=membership_start - timedelta(days=5),
                client_confirmed_at=membership_start - timedelta(days=4),
                successful_at=membership_start - timedelta(days=3),
                verified_at=membership_start - timedelta(days=2),
            ),
            RecruitmentPlacement(
                recruiter_id=people["star@label.ph"].id,
                musician_id=people["aria@musika.ph"].id,
                client_id=people["sunset@bar.ph"].id,
                opportunity_key=opportunity_key("Acoustic Fridays", TODAY + timedelta(days=7), "Vocalist"),
                project_name="Acoustic Fridays",
                description="Weekly acoustic sessions for the venue.",
                role_needed="Vocalist",
                location="Makati",
                performance_date=TODAY + timedelta(days=7),
                compensation=Decimal("4000"),
                requirements="Two 45-minute sets.",
                message="The venue selected you for its Friday series.",
                fee_amount=Decimal("175"),
                fee_payer="client",
                status="pending_client",
                payment_status="pending",
                musician_accepted_at=membership_start - timedelta(days=1),
            ),
            RecruitmentPlacement(
                recruiter_id=people["opm@records.ph"].id,
                musician_id=people["rey@musika.ph"].id,
                client_id=people["club@cebubeats.ph"].id,
                opportunity_key=opportunity_key("OPM EP Session", TODAY + timedelta(days=21), "Producer"),
                project_name="OPM EP Session",
                description="Producer for a five-track OPM EP.",
                role_needed="Producer",
                location="Cebu",
                performance_date=TODAY + timedelta(days=21),
                compensation=Decimal("12000"),
                requirements="Mixing and mastering included.",
                message="We would like you to produce the EP.",
                fee_amount=Decimal("175"),
                fee_payer="recruiter",
                status="pending_musician",
                payment_status="pending",
            ),
        ]
        for row in placements + applications + invites + reviews:
            db.add(row)
        await db.flush()

        successful = placements[0]
        db.add(
            RecruitmentFeeTransaction(
                placement_id=successful.id,
                payer="recruiter",
                amount=Decimal("175"),
                status="pending",
                provider="manual",
            )
        )
        for placement, actions in (
            (placements[0], ["created", "verified"]),
            (placements[1], ["created", "musician_accepted"]),
            (placements[2], ["created"]),
        ):
            for action in actions:
                db.add(
                    RecruitmentPlacementAudit(
                        placement_id=placement.id,
                        action=action,
                        note="Demo seed record",
                    )
                )
        await db.commit()

    print("Seed complete.")
    print("Logins (password: password123):")
    for musician in MUSICIANS:
        print(f"  {musician[1]:<28} musician  {musician[0]}")
    for client in CLIENTS:
        print(f"  {client[1]:<28} client    {client[0]}")
    for recruiter in RECRUITERS:
        print(f"  {recruiter[1]:<28} recruiter {recruiter[0]}")
    for admin in ADMINS:
        print(f"  {admin[1]:<28} admin     {admin[0]}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Seed the Musika demo database.")
    parser.add_argument("--force", action="store_true", help="Wipe existing rows before seeding.")
    args = parser.parse_args()
    asyncio.run(seed(args.force))


if __name__ == "__main__":
    main()
