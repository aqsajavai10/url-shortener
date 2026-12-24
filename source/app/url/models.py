import secrets

from sqlalchemy.orm import Mapped, mapped_column

from source.core.models import Model


class UrlModel(Model):
    __tablename__ = "Urls"

    url: Mapped[str]
    shortened_url: Mapped[str] = mapped_column(
        default=lambda: secrets.token_urlsafe(5), index=True, unique=True
    )
    times_clicked: Mapped[int] = mapped_column(default=0)
