import logging

import firebase_admin

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.responses import RedirectResponse
from firebase_admin import credentials, firestore
from google.api_core.exceptions import GoogleAPIError

from app.auth import get_current_user_id
from app.config import settings
from app.firestore_service import FirestoreService
from app.models import ShortenRequest, ShortenResponse

logger = logging.getLogger(__name__)

app = FastAPI(title="URL Shortener API")

firebase_cred=credentials.Certificate(settings.firebase_credentials_path)

if not firebase_admin._apps:
    firebase_admin.initialize_app(
        firebase_cred,
        {
            "projectId":settings.firebase_project_id
        }
    )

db=firestore.client()

store=FirestoreService(db)



@app.get("/health")
def health_check()->dict:
    return {"status":"ok"}


@app.post("/api/v1/shorten", response_model=ShortenResponse)
def shorten_url(
    payload: ShortenRequest,
    user_id: str = Depends(get_current_user_id),
) -> ShortenResponse:
    try:
        link = store.create_link(
            long_url=str(payload.long_url),
            user_id=user_id,
        )
    except GoogleAPIError as exc:
        logger.exception("Firestore error while creating link")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Could not save link. Check Firestore configuration.",
        ) from exc
    except RuntimeError as exc:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=str(exc),
        ) from exc

    base = settings.base_url.rstrip("/")
    return ShortenResponse(
        code=link.code,
        short_url=f"{base}/r/{link.code}",
    )


@app.get("/api/v1/links")
def list_links(user_id: str = Depends(get_current_user_id)) -> dict:
    try:
        links = store.list_links_by_user(user_id=user_id)
    except GoogleAPIError as exc:
        logger.exception("Firestore error while listing links")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Could not load links. Check Firestore configuration.",
        ) from exc

    return {"links": links}


@app.get("/r/{code}")
def redirect_short_url(code:str):

    link=store.get_by_code(code)

    if not link or not link.get("is_active",True):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Short URL not found",
        )

    store.increment_click_count(code)

    return RedirectResponse(
        url=link["long_url"],
        status_code=status.HTTP_302_FOUND
    )