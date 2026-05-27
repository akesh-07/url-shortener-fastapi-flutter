from datetime import datetime, timezone
from typing import Optional

from google.cloud.firestore_v1 import Client, Increment
from google.cloud.firestore_v1.base_query import FieldFilter

from app.models import LinkDocument
from app.shortener import generate_code

LINKS_COLLECTION = "links"


class FirestoreService:
    def __init__(self, db: Client):
        self.db = db

    def get_by_code(self, code: str) -> Optional[dict]:
        doc_ref = self.db.collection(LINKS_COLLECTION).document(code)
        doc = doc_ref.get()
        return doc.to_dict() if doc.exists else None

    def create_link(self, long_url: str, user_id: str, max_attempts: int = 5) -> LinkDocument:
        for _ in range(max_attempts):
            code = generate_code()
            existing = self.get_by_code(code)
            if existing:
                continue

            payload = LinkDocument(
                code=code,
                long_url=long_url,
                user_id=user_id,
                created_at=datetime.now(timezone.utc).isoformat(),
            )
            self.db.collection(LINKS_COLLECTION).document(code).set(payload.model_dump())
            return payload

        raise RuntimeError("Could not generate unique short code")

    def increment_click_count(self, code: str) -> None:
        doc_ref = self.db.collection(LINKS_COLLECTION).document(code)
        doc_ref.update({"click_count": Increment(1)})

    def list_links_by_user(self, user_id: str, limit: int = 50) -> list[dict]:
        # Filter-only query avoids a composite Firestore index; sort in memory.
        query = (
            self.db.collection(LINKS_COLLECTION)
            .where(filter=FieldFilter("user_id", "==", user_id))
        )
        items = [doc.to_dict() for doc in query.stream()]
        items.sort(key=lambda item: item.get("created_at", ""), reverse=True)
        return items[:limit]
