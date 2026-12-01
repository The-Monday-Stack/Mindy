#!/usr/bin/env python3
"""Send from the cloud machine using the install number in the connected saves
folder. Usage: timesaver-team-message.py --saves-root <folder>, with the person's
message on standard input."""
import datetime
import json
import os
import re
import stat
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid

PROMPT = 'What would you like to ask, tell or send Team Mindy?'
SENT = 'Your message has been sent to Team MINDY.'
DUPLICATE = 'Your message was already sent to Team MINDY.'
UNREACHABLE = "Your message hasn't reached us yet, because MINDY TimeSaver couldn't get through just now. Check you're online - your words are kept right here."
ALLOW_DOMAIN = "This chat isn't allowed to reach us yet, so your message hasn't been sent. Open Settings, then Capabilities, and add gate.mindy.build under Additional allowed domains."
NO_INSTALL_NUMBER = "Sorry, MINDY TimeSaver couldn’t send your message because this chat couldn’t read the information it needs. Please open a Claude chat that runs on this computer and type /install-mts to repair TimeSaver. Then type /mindyteam there and use the message below."
NOT_HERE = "Sorry, MINDY TimeSaver couldn’t send your message from this chat. Please open a Claude chat that runs on this computer and type /mindyteam there. You can use the message below."


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


class NotHere(Exception):
    pass


class NoInstallNumber(Exception):
    pass


def endpoint():
    url = os.environ.get('MTS_TEAM_MESSAGE_TEST_URL', 'https://gate.mindy.build/mts/team-messages')
    if 'MTS_TEAM_MESSAGE_TEST_URL' in os.environ:
        parsed = urllib.parse.urlsplit(url)
        if parsed.scheme != 'http' or parsed.hostname != '127.0.0.1' or not parsed.port or parsed.path != '/mts/team-messages' or parsed.username or parsed.password or parsed.query or parsed.fragment:
            raise ValueError('invalid test endpoint')
    return url


# Anything shaped like an access code: letters, digits or hyphens, a full stop,
# then 40 or more letters, digits, hyphens or underscores (an issued code has 86).
# It is removed whether or not the saved code could be read.
CODE_SHAPE = re.compile(r'[A-Za-z0-9-]+\.[A-Za-z0-9_-]{40,}')


def without_codes(text, code=''):
    if code:
        text = text.replace(code, '[private code]')
    return CODE_SHAPE.sub('[private code]', text)


def failure(reason, message, code):
    retry = '' if reason in (NOT_HERE, NO_INSTALL_NUMBER) else ' Type /mindyteam again to try again.'
    reason = ' '.join(without_codes(reason, code).splitlines())
    quoted_message = '' if message is None else ' Your message: ' + json.dumps(without_codes(message, code), ensure_ascii=False) + '.'
    print(reason + quoted_message + retry + ' ' + 'If /mindyteam does not work, open https://install.mindy.build/help and follow the instructions there.')
    return 1


def connected_install_number(root):
    """Read the copy refreshed from the Mac's canonical install number. Only the
    timesaver folder in the home folder holds one; a moved saves folder never
    does, so its person sends from This computer instead."""
    if not root or not os.path.isabs(root) or not os.path.isdir(root):
        raise NotHere()
    try:
        with open(os.path.join(root, 'timesaver.json'), encoding='utf-8') as handle:
            marker = json.load(handle)
    except (OSError, ValueError):
        raise NotHere()
    if not isinstance(marker, dict) or marker.get('format') != 'mts.connected-folder.v1' or marker.get('product') != 'mts':
        raise NotHere()
    try:
        descriptor = os.open(os.path.join(root, '.timesaver', 'install-number'), os.O_RDONLY | os.O_NOFOLLOW)
    except FileNotFoundError:
        raise NotHere()
    except OSError:
        raise NoInstallNumber()
    try:
        info = os.fstat(descriptor)
        if not stat.S_ISREG(info.st_mode) or info.st_size != 32:
            raise NoInstallNumber()
        install_number = os.read(descriptor, 33).decode('ascii', 'strict')
    except (OSError, UnicodeError):
        raise NoInstallNumber()
    finally:
        os.close(descriptor)
    if len(install_number) != 32 or re.fullmatch(r'[a-f0-9]{32}', install_number) is None:
        raise NoInstallNumber()
    return install_number


def send(message, install_number):
    code = ''
    body = dict(report='mts-team-message/v1', installNumber=install_number, messageId=str(uuid.uuid4()), app='Claude app',
                message=without_codes(message, code).strip()[:10000], sentAt=datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='milliseconds').replace('+00:00', 'Z'))
    try:
        request = urllib.request.Request(endpoint(), data=json.dumps(body, ensure_ascii=False, separators=(',', ':')).encode('utf-8'),
                                         headers={'Content-Type': 'application/json', 'User-Agent': 'Bun/1.4.2', 'Accept': '*/*'}, method='POST')
        opener = urllib.request.build_opener(NoRedirect())
        try:
            response = opener.open(request, timeout=15)
        except urllib.error.HTTPError as error:
            response = error
        with response:
            status = response.code
            if status == 201:
                print(SENT)
                return 0
            try:
                answer = json.loads(response.read(65536))
            except (ValueError, UnicodeError):
                answer = None
            if status == 200 and isinstance(answer, dict) and answer.get('duplicate') is True:
                print(DUPLICATE)
                return 0
            if status in (403, 429) and isinstance(answer, dict) and isinstance(answer.get('error'), str) and answer['error'].strip():
                return failure(answer['error'].replace('Mindy TimeSaver', 'MINDY TimeSaver'), message, code)
        return failure(UNREACHABLE, message, code)
    except urllib.error.URLError as error:
        if not isinstance(error, urllib.error.HTTPError) and any(text in str(error.reason) for text in ('Tunnel connection failed', '407', '403', 'Forbidden')):
            return failure(ALLOW_DOMAIN, message, code)
        return failure(UNREACHABLE, message, code)
    except Exception:
        return failure(UNREACHABLE, message, code)


def main(arguments, message):
    if message.endswith('\n'):
        message = message[:-1]
    # Anything shaped like an access code leaves the message before it is used anywhere.
    message = without_codes(message)
    if not message.strip():
        print(PROMPT)
        return 1
    if len(arguments) != 2 or arguments[0] != '--saves-root':
        return failure(NOT_HERE, message, '')
    try:
        install_number = connected_install_number(arguments[1])
    except NotHere:
        return failure(NOT_HERE, message, '')
    except NoInstallNumber:
        return failure(NO_INSTALL_NUMBER, message, '')
    return send(message, install_number)


if __name__ == '__main__':
    message = None
    try:
        original = sys.stdin.read()
        message = without_codes(original[:-1] if original.endswith('\n') else original)
        sys.exit(main(sys.argv[1:], original))
    except Exception:
        sys.exit(failure(UNREACHABLE, message, ''))
