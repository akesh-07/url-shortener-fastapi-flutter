from pydantic import BaseModel, HttpUrl


class ShortenRequest(BaseModel):
    long_url: HttpUrl


class ShortenResponse(BaseModel):
    code: str
    short_url: str


class LinkDocument(BaseModel):
    code: str
    long_url: str
    user_id: str
    created_at: str
    is_active: bool = True
    click_count: int = 0
