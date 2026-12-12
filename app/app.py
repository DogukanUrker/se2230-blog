"""SE 2230 term project: a small blogging platform on MySQL 8 and Flask.

Run it from this folder:
    pip install -r requirements.txt
    cp .env.example .env        (then set DB_PASSWORD and SECRET_KEY)
    flask run
"""
from urllib.parse import urlencode

from flask import Flask, render_template, request

import admin
import auth
import db
import posts
import social
import stats
from config import Config


def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    app.teardown_appcontext(db.close_db)

    for module in (auth, posts, social, stats, admin):
        app.register_blueprint(module.bp)

    app.jinja_env.globals["csrf_token"] = auth.csrf_token

    @app.template_filter("day")
    def format_day(value):
        return value.strftime("%d %b %Y") if value else ""

    @app.template_filter("minute")
    def format_minute(value):
        return value.strftime("%d %b %Y, %H:%M") if value else ""

    @app.template_filter("paragraphs")
    def split_paragraphs(text):
        return [part.strip() for part in text.replace("\r\n", "\n").split("\n\n") if part.strip()]

    @app.template_global()
    def pager_query(page):
        """Query string for another page, keeping the search text."""
        args = request.args.to_dict()
        args["page"] = page
        return urlencode(args)

    @app.errorhandler(400)
    @app.errorhandler(403)
    @app.errorhandler(404)
    def http_error(err):
        messages = {400: "bad request", 403: "you are not allowed to do this",
                    404: "this page does not exist"}
        return render_template("error.html", code=err.code,
                               message=messages.get(err.code, "error")), err.code

    return app


app = create_app()

if __name__ == "__main__":
    app.run(debug=False)
