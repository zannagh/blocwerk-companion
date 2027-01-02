# Blocwerk app: technical notes

Details for people who build, test or release the app, or want to know exactly how a feature behaves. The overview is in the [README](../README.md).

## Styling

`BlocwerkCompanion/Theme` holds the web app's design tokens (colours for light and dark, type,
spacing, radii, shadows) and the shared buttons and components. The bottom bar is the web app's phone
bar: Browse, Activity, Home, Tools and Profile (`AppTab`, `TabBarState`). Home opens the home wall, or asks for
one while none is set; signed out it is not there. A live session's tab takes its place. During a session on a wall
or in a gym, Browse opens the boulder last looked at there (`LastBoulders`, only in memory), and tapped again the wall's boulder
browser or the gym's page (`SessionBrowse`); a form or an editor left open stays. `AppTab+Screen.swift` is the page
registry: every tab is a native view. Wall scan is a tool (Tools > Wall scan, with Saved scans); settings live under Profile.
The fonts Bricolage Grotesque and Manrope are bundled under the SIL Open Font License 1.1, with
their licences in `Theme/Fonts` and under *Settings > Acknowledgements*.
The app icon (with its dark and tinted variants) is the web app's
mark, redrawn at 1024 pixels by `swift scripts/make-icon.swift`. In debug builds the launch
arguments in `DebugLaunch` open a tab, tool or settings directly, and `-bwAuthStub signedIn|signedOut|confirming|signingIn`
shows the Profile with a sample account, the sign-in screen or its match code step without Keychain or network.

## Climbs by grade

*Log by grade* in Activity's add menu starts a session in no place; the session page then has a grade pad (`Activity/Grades`):
a grade, then Attempt, Send or Flash, then Undo for the climb just logged.

- The menu entry shows only after `GET /api/v1/me/grade-ascents` answered 200; an older instance answers 404.
- A start ends an open session on the instance. The sheet names that session, and only that one is ended: if another one
  is live by then, nothing is started.
- A climb that got no usable answer within 8 seconds is kept on this iPhone, in the queue of the other marks, with the
  `clientRequestId` and the time of the tap: had the first try arrived, it does not count twice. The pad says so, with
  *Undo* until it is sent; the gym's page lists it on top of *Your climbs here*. When the first try may have arrived, *Undo*
  says so and the climbs are read again. A climb the instance refuses is not kept:
  the pad says why and keeps the pick.
- Starting a session and opening a gym's page need a connection.
- The Font/V switch saves the account's scale. It changes only the labels: a 6A picked in Font is sent as 6A.
- *Log a past session* (in the same sheet) adds a session that is over: start and length first, then its climbs, which
  the instance puts at its start. A live session stays open. *Save to Health* counts it as ended on this iPhone, but
  hears of it only on *Done*, when its climbs are in: a session long over is written at once, with the energy of what
  was logged by then. One from before the day *Save to Health* was switched on is never written, and its attempts are
  not asked for. If the app is closed before *Done*, the session stays in Blocwerk and is not written to Health.
- Debug: `-bwTabSamples session,grades` shows the pad, with `failing` nothing is saved.

## Hold editor

*Edit holds* fills the screen; the tab bar is away while it shows. Pick a tool at the bottom (Select, Add, Shape, Colour,
Mark); the active one tapped again shows its relatives (Remove, Cut in two, Join two, Copy look: the first hold tapped gives
its colour and grip type to the next ones). The picked hold's card has its name, grip type and material under *More*. One
finger moves the picked hold when the drag starts on it, else the photo; two fingers always move and zoom, up to 9 times.
Each edge of the photo can be brought to the middle of the screen. Undo and redo cover the unsaved edits: loading, saving and *Discard* end them. Cutting and joining are saved at once and have their own undo, also in the menu. A Wall Training photo's labels can be cut and joined the same way where the instance states contract 1.3.0 or newer (`GET /api/v1/info`); an older one is offered nothing. After either, the labels are read again at their new stamp; where that fails, or a change got no answer, the editor offers to load the newest labels. While a panel's holds are read (on opening, after a re-detect or a crop) the editor takes no edit. A first read that failed leaves the editor locked, with *Try again*. It is locked the same way while only the copy of the wall saved on this device could be read: its photo may be from before a crop made elsewhere. Known gap: a read after a cut, a join or a re-detect that is skipped or fails is not tried again by itself. The stage is
UIKit, because redrawing hundreds of outlines is too slow for every frame: during a gesture they are only transformed.

*Shape* shows the picked hold's points, as many as fit side by side at this zoom. Drag one (the unseen ones beside it go
along), tap the line to add one, or remove the picked one. *Smooth it* turns the outline into a curve through a few points
(`OutlineSpline`), which are then what is moved; the numbers are the server's own (`TestFixtures/spline-densify.json` is the
server's fixture). An outline that would cross itself or leave the photo is not taken. An older
instance takes no curve points, name, kickboard or base on an added hold: what its answer lacks goes along in a second save
(`EditedHold.completing`). While a point is held, the magnifier comes with a resting or slow finger and
goes with a fast one (`PrecisionLens`).

Under *More* the card also lists the boulders that use the hold, with their grade, a dot in the colour of what the hold is in it (start, top or plain), and
whether one is a draft or historic; with nothing unsaved a tap opens the boulder.

*Sits on*, under *More*, says which hold the picked one is screwed onto; *Put on another hold* asks for a tap on it. Of a new
hold nobody has said it of nothing is sent, and the instance puts it on a clearly larger hold it lies on. The holds are drawn
and tapped in the web's order (`HoldPile`): larger ones first, a base before what sits on it.

*Pull*, behind *Mark*, goes from hold to hold, where the instance takes pull directions: a drag from a hold's middle points
it; a tap chooses a hold, and while one is chosen every tap points that one (*Done* lets it go). Under *Squeeze* a drag
across a pinch, thumb to fingers, draws its axis. Elsewhere the drag moves the photo, as two fingers always do.

*Brush* and *Eraser* paint area on or off the hold with one finger; a stroke is one step, and a second finger takes it back
and moves the photo. `OutlineBrush` draws the outline and the stroke into a grid and traces the part that hangs together with
the hold, without holes. It gives the web editor's numbers: `TestFixtures/brush-strokes.json` was made with the web's
`shape-brush.js`. The cases with a `frame` are strokes at the photo's edge, and follow a rule that `shape-brush.js` needs as
well: every cell whose centre is beyond the photo is emptied, once after the old outline is drawn and again after the stroke
is; the traced points are then moved onto the photo's edge before they are thinned. The brush has its size on the screen, so zooming in makes it finer. The magnifier stands higher above a
larger brush, by its radius. A smooth outline has corners again after a stroke.

After a wall update the button with the number highlights what it changed (`change` of the panel's holds): the photo goes
dark but for the holds that are new, moved, changed or not found, a chip shows one kind alone, and the arrows go from one
to the next. Colours, lines, signs and the order are the web editor's. A hold the update did not find is on the photo only
under a highlight that names it, while it is picked, or with an unsaved edit. An instance that does not send `change` has
no button. Debug: `-bwHoldChanges YES` with `-bwWallFixtures YES`.

## Gyms

The Walls tab has a switch *Gyms | My Walls* (`Gyms`) once `GET /api/v1/gyms` answered 200; that is remembered per instance.
An older instance answers 404 and shows the walls alone. A gym's page is up to three pages to swipe between (`Gyms/Pages`), with its name
and *You're in a session here* above all of them. *Info* has *Run this gym* for its team, the address, the setting plan, the
reader's own climbs and the walls. *Map* opens first: while the whole floor shows, a finger turns the page, and zoomed in it
moves the map; a panel comes with a tapped section or boulder and with the filter, and a drag down closes it. *Sections* has
all floors one under the other, with the grade pad folded on top under *Not in a section? Log by grade*. A gym without a map
has *Info* and *Sections*. On its side the phone shows the map beside one column. A visitor has the same pages.

- Every climb belongs to a session. A grade tapped while none is open in this gym asks first: *Climbing now*, or *End it and
  start here* for a session elsewhere, or *Log a past session*. The tapped grade stays picked, also in the past session.
  With a session open here nothing is asked.
- As in no place, only the session that was shown is ended. A start whose answer was lost is found at the next try.
- A wall of the reader's own list, or any wall for the gym's admins and moderators, opens with the account; another one opens
  read-only as a public wall, on an instance other than blocwerk.app in the browser.
- A section shows its boulders by the day they were set, with a filter by colour and grade, and its archive. A row opens
  the boulder: log, rate, comment, add a beta video and report, as on the web. Marks go through the queue like a wall's
  (they carry the section's id). Grade votes and the bubble on a disputed grade work as on a wall (see `GradeVoteCard`), over
  `.../gyms/{g}/boulders/{b}/grade-vote` and `.../sections/{s}/grade-disputes`; who can't vote any more can still take their
  vote back there. An instance without
  `GET /api/v1/gyms/{g}/boulders/{b}` answers 404: the list then stays to look at, with *Log or comment on the web*. One
  without `GET /api/v1/gyms/{g}/sections` shows no sections at all.
- Adding a boulder, editing it, *It's gone from the wall* and bringing it back are offered only by what the instance says the
  reader may do (`mayAdd` of the section; `mayEdit`, `mayGrade`, `mayArchive`, `mayBringBack` and `goneBySamePerson` of the
  boulder). An older instance sends none of them and nothing is offered. These changes need a connection; they do not go
  through the queue. Where the published map draws the section, both forms also take the boulder's place by a tap (`place`,
  contract 1.10.0); an edit sends it only when it was moved, and `clearPlace` to take it off. An add keeps its `clientRequestId` until it is confirmed, so trying again adds no second boulder.
- The people who run the gym find *Change this section* under its boulders (`mayManage`): rename, *This section was reset* and
  its undoing (`lastReset`, whose `at` goes back exactly as it came), close and open. On *Info > Sections* they add sections and
  find the closed ones, once `GET .../sections/closed` answered; an older instance answers 404.
- On a boulder's page they also find *What the gym shows* under *Style*: which of the climbers' tags are hidden from
  everybody (`hiddenStyles`, `PUT .../styles/hidden`, contract 1.11.0). An older instance sends no `hiddenStyles`.
- A gym's own grades (contract 1.4.0): while they are on, a boulder of a section shows its level's name instead of the grade,
  in the lists, on its page and on the map, and its page says the level's range, with *hard* or *soft for its level*. Adding
  takes a level; the people who run the gym may also say the grade within it. An edit sends `levelId` only when a level or
  grade was picked there: with an unchanged boulder and no `grade` it would make an exact one rough. An older instance sends
  none of the fields, and nothing changes. The filters of the map and of a section then offer the levels that hang there; the
  map's kept filter holds them as `level:<id>` and is read and written with `?levels=true`. A vote on a boulder's grade is given in
  levels too (`levelId`), with the votes' columns by level; at an open top the set grade is no vote and the grades above it
  stand beside the levels. Profile → App, "In gyms with their own grades, show me" (`gymGrades`, only where the instance sends
  it): with *My usual scale* a rough grade reads `~6B` (`≥ 7B` at an open top), filters and votes go by grade, and the map's
  kept filter is read and written without `?levels=true`, so a kept range of levels stays. The table of levels is edited on
  the web.
- *Suggest a gym* and *Gym settings* (name and address, the team, what climbers can do) are in the app; the gym's own
  grades are edited on the web.
- *Reports* on a gym's page lists what was reported in its sections (`.../gyms/{g}/reports`, contract 1.11.0), with *Keep it*
  and deleting it or taking it down. An older instance answers 404 and the page leads to the web.
- A gym's admins bar whoever left something (`.../gyms/{g}/bars`, contract 1.11.0) from a report, or from the menu on a
  comment, clip, message or boulder; the menu has it once `GET .../bars` answered, which only admins may read. The settings
  list who is barred, with taking down what they added and lifting the bar.
- A gym's admins make and take back invitations in its settings (`.../gyms/{g}/invitations`, contract 1.11.0). The link is
  shown once, when it is made. `/gyms/invitation#{token}` opens a page that says what is offered and asks; pasted under
  *Join a wall* it opens the same page. A tapped link still opens the website, as the association file does not list it.
- Debug: `-bwTabSamples gyms` with `-bwWallFixtures YES`; more words: `session` (one is open on a wall), `session,gym` (one is
  open in the first gym), `failing`. `-bwSectionRole climber|team`: what a climber or the gym's team may change in its sections.

## Needs your attention

A row on Profile, with a red count there and on Profile in the bar, and a page of everything that waits
(`GET /api/v1/me/attention`, app API 1.24.0). An older instance answers 404: then neither row nor count shows. The app
answers requests to join a wall and disputed grades itself (a disputed grade only after reading the votes again); every
other answer is given on the website. Entries open in the app where it has the page, else on the website. Debug:
`-bwAttention full|empty|many|old` and `-bwOpenAttention YES`.

## Who asks to join

From app API 1.28.0 a wall's admins see the account's name and e-mail address of who asks to join, in *Wall Settings >
Requests* and on the attention page, where the address can be copied. The request form says so before sending and shows
both (`account` of `GET …/access-requests`), and only then sends `showsAccount`. Below 1.28.0, or without those values,
the form is the older one with its optional name. Debug: `-bwTabSamples none,public` and `-bwAttention full`.

## Wall Training

*Tools > Wall Training* lists each photo with what became of it in the web list's words: its stage, a note where the
stage leaves something out (changes not sent, a newer version waiting or not taken) and why an administrator kept the
newest version out. The versions of a photo say the same, and one that a later one took the place of says so. The keys
come with server contract 1.7.0 (zannagh/blocwerk#1061); from an older server, and for a stage the app does not know,
the list shows `state` as before.

In the label editor, the card of a hold nobody has checked asks whether it is a hold with the right outline; *Right*
brings the next one, in the instance's order (the unsure ones first), and *Not sure after all* takes it back. Offered
from server contract 1.7.0. A hold changed and not saved yet is not asked about.

From contract 1.12.0 the label editor has the wall editor's *Pull* tool too (pull direction and a pinch's squeeze axis;
no products). An arrow says nothing about the outline: it checks no hold.

*Finish this photo* opens one sheet, as the web's: does every hold have an outline, is a person in the photo, who took
it; then the instance's statement and *Send for training*. Sending saves where the photo is from and the answer about
the holds, then confirms the labels as a version; a send that stopped halfway is sent again. It takes the place of the
source form, the check and *Confirm*.

*Wall Settings* has the web's card *Help improve hold detection* for the wall's owner (the instance answers 404 to
anybody else, and an older one has no route: no card then). The card shows what is used and what is not in the instance's words
(contract 1.18); an older instance sends none, and then switching on is left to the website. Switching on shows the
notice where it is unread and the wall's text, both from the instance; switching off names how many training photos are taken back, counted as the question is asked. *Make training photos
now* lists the panels before it makes them.

Where the app ends a wall update (the look-over is finished, or the update is applied) the same list is offered with
*Make training photos of this update?*, only to an owner whose switch is on. The crop sheet says when saving takes the
panel's training photo back.

## Apple Health

Off until switched on under *Profile > App > Apple Health*, and only against an instance with the Health routes.
The app reads climbing workouts and their effort rating; see below for writing. A clearly matching workout sets
the matching activity's length when the app opens or comes back, and after a session ends; the activity's page has Undo,
and offers the workouts that were not applied by themselves. A typed length stays. Looked at: from 48 hours before
switching on, at most 14 days back. A workout changed or deleted in Health does not remove times already applied.

- Applied by itself only when the workout covers at least half of the time between the first and last logged item.
- A workout picked by hand is not swapped for another one later.
- Refused times are not sent again until the activity, the workout or an activity at that time changes.
- Switching off works without the instance; it is told on a later run and then deletes its Health times. Signing out
  tries it first, says so when the instance cannot be reached, and keeps it for the next sign-in to that account.
- After a reinstall the switch is off on the device. Switched on again, only the last 48 hours are applied by themselves,
  because what was undone before is no longer known. The stored times can also be deleted without switching on.
- The settings say how many activities take their length from Health.

*Save to Health* is a second switch, also off by default and per account of an instance. It writes a climbing session the
climber ended on this iPhone, or added there afterwards, as an indoor climbing workout with its start, end, time zone, effort rating and estimated
active energy, and nothing else, when no climbing workout of another source (a Watch, another app) shares any time with it. Workouts of other
kinds do not count:

- Only the iPhone that ended a session writes it and keeps it in step; another iPhone or iPad on the account never
  notes, changes or deletes it, whatever Health's sync shows it and in whatever order. Each workout carries the writing
  iPhone's mark, kept in the Keychain on that device only (it outlives a reinstall and never moves to another device),
  so after a reinstall the app takes back the workouts with its own mark, for activities the instance lists for that
  account, and keeps them in step again (its other memory is not in backups). A workout of an activity the instance no
  longer lists is then left alone, since the sync mark does not say which account wrote it. Workouts written by older
  builds carry no device mark and are not taken back; a phone restored from a backup onto new hardware has a new mark.
  After the instance's address changes, its workouts carry the old address's hash and are no longer followed; *Remove
  Blocwerk workouts from Health* still deletes them.
- Written from 15 minutes after the end, when the app is open; only sessions from the day of switching on. Not written:
  under 10 minutes, hangboard or pull-ups only, gym imports, sessions closed automatically.
- A changed length or rating changes the workout for up to a year; a deleted activity, or a climbing workout of another
  source that appears later, removes it. That is looked at when the app opens or comes back to the front, and,
  through Health's background delivery (immediate), whenever workouts change in Health, also while the app is closed.
  That background check only removes duplicates of the last two days and tells Health it is done within 20 seconds; it
  reads the stored key without asking the instance anything or signing in, and uses the account last seen there. After
  a sign-out, a new key or another account it is skipped until the app has opened with that account, and it is
  skipped with the Face ID lock armed, whose key is read only when the app is opened. A rating goes with the workout version it belongs to. One the climber deletes in Health is not written again, and a rating deleted there is
  set again only when it changes in Blocwerk.
- The energy counts toward the Move ring and is marked as an estimate: attempts × 40 s at 8.8 MET ("rock climbing, free
  boulder", 2024 Adult Compendium of Physical Activities), the rest of the session at 1.8 MET, less 1 MET resting over
  the whole session, as Active Energy leaves resting energy out; kcal = MET × kg × hours. The attempts are the higher of
  the ones logged and the climber's own count, asked for when the session ends here; the weight is Health's newest,
  else one entered in the app (one per phone, in a file left out of backups), else 70 kg. A new workout version gets a new estimate, which replaces the old one.
- Apple does not say whether reading was refused. While Health shows no workout of any other source, nothing is
  written, neither added nor edited; the settings and the screen after a session say so, with how to allow reading.
- Each recent session says what became of it, on its activity page and in the settings: saved, waiting (and until
  when), not saved and why (not ended on this iPhone, another source's climbing workout, deleted in Health, Health
  shows no other workouts), or the error of the last try. A clean-up that fails (an older version, a removal) is
  logged and shown there and does not hold back writing the other sessions; only a deletion by the climber that could
  not be noted does.
- A session counts as ended on this iPhone when its own End closed it: by the activity the instance names, else by
  the activity whose session times share time with it. A lost answer to End is asked again, and the instance's end
  time still says whether this tap closed it.
- The mark `blocwerk:<instance hash>:<activity id>` (sync identifier) keeps the app from reading its own workouts back and
  from writing one twice. Only this app's own workouts are ever changed or deleted.
- *Remove Blocwerk workouts from Health* deletes all of them. Signing out switches off and leaves them; a key that stops working does not switch off.

The App Store profile must contain HealthKit with background delivery; `scripts/archive.sh` records both entitlements for
the export.

## Signing in

*Profile > Sign in* first shows a match code (`XXX-XXX`, from the PKCE challenge; the instance's
consent page shows the same code, so a link someone else started stands out). *Continue* opens the
instance's `/device-link` page in a browser sheet
(`ASWebAuthenticationSession`, sharing Safari's cookies). The web app signs you in if needed (any
provider, two-factor included) and asks to link this iPhone. On *Link* it redirects to
`blocwerk-companion://auth?code=…&state=…`; the app checks the state and trades the one-time code
plus its PKCE verifier (S256) at `POST /api/device-link/token` for a personal API key named
"iPhone: <device name>".

- The key is kept in the Keychain (`AfterFirstUnlockThisDeviceOnly`), one per instance address, and
  sent as `Authorization: Bearer bwk_…`. Switching instances picks up that instance's key.
- *Profile* shows the account (`/api/v1/me/account`, avatar from `/api/v1/me/avatar`). *Sign out*
  revokes the key on the instance (`DELETE /api/v1/me/api-key`) when it can be reached and always
  deletes it here. The key also shows up under *API keys* on the web and can be revoked there.
- *Sign in with username* takes the password, then the authenticator's code or a recovery code (from 1.8.0 of the
  instance on). The last recovery code signs in only in the browser, where it switches two-factor off as well; the
  sheet says so and goes on there. *Profile > Security* warns at three codes or fewer; new ones are made on the web.
- Any 401 from the instance means the key stopped working: the app forgets it and shows sign-in.
- Wall scan needs no account. Debug builds also accept `http://localhost` and `http://127.0.0.1` as
  the instance address, for a server on the same Mac.

## Wall members

The wall's overview has *Manage this wall* under *Invite* and *Visit*: the settings, panel photos and 3D scans for a wall
admin, the hold pages for whoever may edit holds. Its last row is *Leave wall*, or *Delete wall* for the owner. A reader who
is no member sees neither.

A wall admin changes a member's role on the wall's Members page, including *Guest (read-only)*. A hidden account
(see the server's `docs/hidden-accounts.md`) shows there for admins only, marked *Hidden*; it is left out of the
count and of the setter picker.

On the same page members decide for themselves whether the wall's kiosk tablet lists them, and with which PIN
(`GET`, `PUT` and `DELETE /api/v1/walls/{w}/kiosk/me`, contract 1.11.0). An older instance answers 404 and nothing is
offered. The instance never says which PIN stands: after a lost answer the app asks to save it again.

## Report and block

Signed in, other people's comments, beta videos, gallery snapshots and profiles have a ⋯ menu with *Report* and
*Block* (or *Unblock*); a boulder has *Report this boulder* at the foot of its page. The report sheet asks for a reason
(the server's `Blocked` reason is never offered), an optional note of up to 500 characters, and sends
`POST /api/v1/reports`; it then promises a review as soon as possible and offers *Also block*.

- A reported comment, clip or photo is hidden on this iPhone at once. A reported boulder stays on the wall, and a
  reported person stays visible until blocked.
- A block (`PUT /api/v1/me/blocks/{id}`) hides the person's comments, beta videos and activity rows at once, because the
  wall documents are shared and the app filters them itself. Their boulders, counts and members-list row stay; the row
  is marked *Blocked*. A failed block shows them again.
- The block list and the reported items are kept per account and instance under Application Support (not backed up),
  so they hold offline. The list is read again at sign-in, when the app comes to the front and on *Blocked people*.
- Reporting, blocking and unblocking need a connection; offline they say so and change nothing.
- *Settings › Community and safety* has *Blocked people*, *Community rules* (`/terms`) and *Contact and support*
  (`/support`) on the instance.
- The server's word filter refuses text with 400 and a sentence; the app shows it where the save failed. A queued
  comment it refuses shows above the boulder's comments and in the sync panel.
- A profile opened from a wall can be reported on that wall; one opened from no wall can only be blocked.
- Signed out (the demo), the boulder page offers *Report a problem*: a mail to info@blocwerk.app with the boulder's link,
  since the demo has no account to report with.
- A wall admin (the wall list's role) can delete anyone's comment (*Delete for everyone* in its menu,
  `DELETE /api/v1/walls/{w}/comments/{id}`) and anyone's beta video. Both need a connection.
- *Wall Settings › Reports* lists the wall's open reports (or all), with the reason, note and reported text but never
  the reporter, and *Remove* or *Dismiss*. For a boulder or a person *Remove* only marks the report handled; change the
  boulder or remove the member yourself.
- The app creates no accounts (Apple and password sign-in need an existing account, the device link signs up on the
  web); the web asks for the community rules at sign-up. An account that never saw them gets a one-time sheet in the
  app before it comments or adds videos and photos.

## Instances

*Profile > App settings > Blocwerk instances* lists `blocwerk.app` and `experimental.blocwerk.app`
plus any HTTPS address added by hand. One is active; tapping another switches at once. Each keeps
its own key and signed-in state. *Remove* (or *Sign out* on a preset) revokes that instance's key
when it can be reached and deletes it here. `InstanceStore` holds the list (in the app's defaults,
which also takes over the single address older builds stored); code that talks to the active
instance reads `InstanceStore.active`, `pageURL(_:)` and `client`. A fresh install makes `blocwerk.app` active
without asking (`isDefaultChoice`, with a hint for self-hosters in the card) and opens on the Walls tab; there is no
instance prompt. Another instance is added and chosen here: a link to an instance not yet on the list opens nothing,
so a self-hoster adds the address first. Signing in ends the default choice and its hint.

## App and server versions

API requests carry `X-Blocwerk-Client: ios/<app version> (contract <version>)` (`AppContract`), and the app asks the
active instance what it serves (`GET /api/v1/info`). An instance that no longer serves the app's version answers `426`
with `client-update-required`; the app then shows *Update required*, with a link to its App Store page, and keeps what
waits to be sent. Web views send no header, and neither does the system video player when it plays a visitor's clip.
A request without the header is never refused.

## Walls and data sources

The Walls tab reads the same data as the web app's offline client: content-addressed JSON documents per wall
(`Walls/Documents`, mirrors of the server's `Blocwerk.Contracts.Documents`) behind one protocol, `WallDataSource`:

- `HTTPWallDataSource` reads the active instance through its `APIClient` (the device key from sign-in; a 401 signs
  out) and follows the server's `docs/companion-api.md`: `GET /api/v1/me/walls` (the reader's walls in the web's
  order, with member counts and the card photo), `/api/walls/{w}/docs` (the index), `/api/walls/{w}/d/{kind}/{sha}`
  (`wall`, `holds`, `boulders`, `comments`), `/api/walls/{w}/a/{sha}/{width}` (photos) and
  `/api/v1/me/walls/{w}/mine` (the reader's marks). A document is kept on disk only when its bytes hash to its sha;
  documents and photos are cached per instance (by its normalised address) and cleared when that instance signs
  out. Signed out, the tab shows the sign-in card; switching instance starts again from My Walls.
  The index also names the photos an admin removed for good (`removedPhotos`): each read of an index deletes their
  copies in every size (`RemovedPhotos`), and the first time also that reader's scan files, whose close-up tiles do
  not say which photo they are from. A wall this device may no longer read names nothing; its copies go at sign-out.
- `FixtureWallDataSource` reads the same documents captured from a local instance (the browser harness's seeded
  world, as its dev owner, through the cookie routes the offline client uses: its wall list is built from
  `/api/me/cache-summary` and each wall's documents): the `bwfx-*` files in `Walls/Fixtures`, left out of release
  builds. The tests and the
  debug launch argument `-bwWallFixtures YES` use it.
- `ShareTokenWallDataSource` reads one wall with its share token and no account: the instance's demo wall, which
  `DemoWallReader` finds with the anonymous `GET /api/v1/demo` (`{ wallId, name, readToken, updatedAt }`, 404 for
  none). The token goes as `?token=` on that wall's `/api/walls/{w}/…` routes only (documents, photos, feed); no key or
  cookie is sent and the reader's marks are not asked. Its files are cached under their own identity
  (`demo@<host>`), never with a signed-in account's, and the demo opens offline once it was read. The source is
  read-only: the wall and boulder pages show "Sign in to …" (`SignInPrompt`) in place of every write control, the
  members and activity pages point to the sign-in, and the services beside the wall (members, activity, admin)
  are sent to the instance without a key rather than answered by a stub. Which list the Walls tab shows (`WallsTabRules`):
  signed out, the active instance's demo under the sign-in banner (`SignInBanner`), "Loading" while it is asked, and
  Retry with Sign in when it cannot be asked and none was saved (an instance without a demo shows the sign-in card);
  signed in with no wall yet, the demo below *New Wall* and the join card, its pages read through the demo's own
  source; with a wall of one's own, no demo, and its files are removed. It comes back after leaving the last wall or
  signing out. `-bwDemoStub YES` answers the demo from the fixtures (the UI tests), `-bwNoWalls YES` empties the
  fixture list.
- `PublicWallDataSource` reads one public wall for a visitor, without any credential, and keeps nothing of it once it is
  closed. Its Activity and Members pages show what the website shows a visitor, from one answer of
  `GET /api/walls/{w}/visitor` (`VisitorWallModel`): the made-up names belong to one answer, so the two pages never read it
  apart. A boulder's comments and activity come from `.../boulders/{b}/visitor`, its clips from a visit. An older instance
  answers 404: the pages then point to the sign-in and the comments are the visit's. *View in 3D* loads the site's own page
  (`/walls/{w}/3d?frame=app`) without a session. The web view stays on that page, also when the site changes pages by script
  (`View3DNavigationDelegate`). Debug: `-bwTabSamples home,public`, with `older` for such an instance.

Who logged a boulder is asked how it felt (`GradeVoteCard`, `.../boulders/{b}/grade-vote`): one question per graded number
of laps. While others disagree with the set grade, its label has a dashed bubble with what an ascent counts as now ("6C?"),
the page shows the votes as bars, and the setters keep or move the grade. The list reads its bubbles from
`GET /api/v1/walls/{w}/grade-disputes`. A read-only guest sees the bars without the bubble. An instance without votes keeps
the grade proposal card, one without the list of disputes shows no bubble there. Votes are not kept offline.
Debug: `-bwGradeVotes climber|ask|setter`, `-bwDisputes YES`.

Hold information set on the web (server 1.2.0) is shown read-only. A hold's pull direction is a white arrow and a pinch's
squeeze axis two amber arrows pointing in (`HoldArrowGeometry`: photo fractions scaled by the photo's own size). Only the
hold editor's Pull tool draws them, as on the web; on a boulder's photo VoiceOver reads them ("Start hold, pulled down"). The boulder page's
*Holds* card lists the hold products of its holds (picture, manufacturer · name, count, a Buy link for http/https only);
pictures come from `/api/hold-products/{id}/image` and are kept by product and `imageSha` like the photos. The hold
editor carries the three fields but its batch never sends them, so the instance keeps them. An older instance without
them shows nothing new.

A product with a 3D shape on the wall (`models` in the holds document and in the wall's product, app API 1.27.0) has a
*3D* button in the inventory, on a boulder's *Holds* card and on the hold editor's card (there only the shape of the hold
picked; one button per hold of a set elsewhere). Only a signed-in reader is offered it (not the demo or a public wall).
The page (`Walls/ProductModel`) turns with one finger, comes closer by pinch, and has *Turn left* and *Turn right*. The
file is read from `/api/v1/walls/{w}/hold-products/{p}/model?v={sha}` with the device key, never from the address a
document names, checked against its SHA-256 and read by `ProductModelReader`, which takes only the binary glTF the
server writes (one mesh, at most one JPEG, 5 MB). It is kept in `Caches/hold-models` per instance, 100 MB together, the
longest unused going first; signing out removes it with the other caches, and *Offline storage* counts it. The download
is broken off past 5 MB or 60 s (`APIClient+Capped`) and goes past `URLCache`. `ProductModelShader` lights it as the
website's `hold-shape-viewer.js` does: a change to that viewer's lights or camera belongs here too.

## Creating a wall

The people who run a gym find *Add a wall* under its walls (contract 1.11.0 or newer; `POST /api/v1/gyms/{g}/walls`): the
same form without the scan, and the three points of a public wall, all to be confirmed before anything is sent. After a lost
answer the next tap sends the same `clientRequestId`, so the wall is never made twice. *Wall Settings > In a gym* takes a
wall out of its gym (`GET` and `DELETE /api/v1/walls/{w}/gym`), for its owner and the gym's admins. It can't be put back:
the app asks first, and after a lost answer it reads whether the wall is still in the gym.

*New Wall* asks for the name, description and angle and shows the wall photo card, as before; the photo stays
optional. **Scan it instead** (on an iPhone with a LiDAR scanner, or with the mock scan) switches to the scan path and
renames the button to **Create Wall and scan**; **Take a photo instead** leads back. Scan it creates the wall, then runs
the existing steps for it on the same page: the Wall scan recorder, the upload setup fixed to the new wall (it asks for
one wide photo of each panel), the upload's progress, and once the scan has arrived, one question to the instance
whether it can process it. If the instance says no (for example one that does not create walls from scans yet), the app
shows its answer and offers the wall photo in the wall's settings instead. The scan stays on the instance under
*3D scans*. Nothing is retried automatically, except that a question cut short by leaving the page is asked again once
the page shows again.

Until the scan's upload starts, the new wall (its id, instance, signed-in account and when the recorder last opened) is
kept on the device (`ScanFirstMemory`, in the defaults; up to five per account, the most recently used first). Leaving
and coming back, *New Wall* (the newest waiting wall, then the next) and the wall's page offer **Continue scanning** for
it, with the scan already recorded picked again, instead of a blank form that would make the wall a second time. Another
account, even on the same instance, never sees it. Before it is offered, the app checks with the reader's wall list and
the wall's 3D status that the wall still exists, that the reader is still its admin and that it still has no 3D model;
if not, it is forgotten without a word (no answer forgets nothing). It is also forgotten once the upload starts, when
the reader chooses **Make a new wall instead**, **Set the scan aside** or **Take a photo instead**, deletes or leaves
the wall, or signs out. **Create Wall and scan** waits until the instance has said which account is signed in.

Once processing of a scan-first wall's scan has started, the same page waits for the 3D model the scan proposes: it reads
the wall's scans after 5 s, then with a pause that doubles up to a minute before each read, and stops after about half an
hour (the last read is followed at once by "taking a while") or three failed reads in a row (**Check again** starts over;
leaving the page stops it). While it waits, the wall is kept like a wall waiting for its scan (with the scan's id), so the
wall's page and *New Wall* offer **Check the 3D model** and bring the confirmation back; it is forgotten once the model is
checked, scanned again or the wall set aside. The proposal is drawn from the front to
scale: the surfaces in the accent colour with their size and angle, unsure pieces grey with **Part of the wall?** (off
unless switched on), and where the scan stops dashed. Only the main surface's angle (stepper and slider, 0 to 90°) and
the unsure pieces can be changed; the scan's warnings and tips are shown. **Looks right** confirms it with exactly the
angle and the kept pieces, and the wall's holds are found as after any scan; **Scan again** discards it and goes back to
the recorder for the same wall. When the instance answers that nothing waits any more (confirmed elsewhere, another
model, an open update), its words are shown instead. A proposal left waiting is also offered under *3D scans* as
**Check the 3D model**; there **Open the wall** goes to the wall, and since nothing records from that list the buttons say
**Drop this model** (the wall stays without a model) and **Close** after a failed run.

## Panel photos

A wall admin prepares a photo update under *Manage this wall > Panel photos* on the wall's overview. After each photo the app asks which
panel it is, next to the panels' old photos. It preselects the next panel in order, or the one whose old photo is
clearly the most similar (Vision, on the iPhone); nothing is stored before the tap. Photos and answers stay on the
iPhone (also offline) until *Send* hands them to the instance's panel update (`docs/automation-api.md` in the server's
repository), which waits for a confirm on the website. New panels can only be shared as files so far.

*The wall was fully reset* under *Send* starts the wall over (`fullRevision`): it needs a new photo of every panel and the
wall's name typed, and applying it archives every boulder.

When an update fails on the instance, the overview tells the wall's admins why and that the wall is unchanged, with *Try
again* (the panel photos) and *Put away* (discards it), and the panel photos no longer say that they were sent.

For a day after Apply the wall's overview lists the boulders the update put in the archive, each with *Review now* (the
run's `summary.bouldersToArchive`, less those no longer in the archive). Debug: `-bwUpdateDone YES` with `-bwWallFixtures YES`.

## Scan zoom

Where a wall has a scan view (`/api/walls/{w}/scan-view`), zooming into a panel photo past 1.5× fades in tiles of the
wall's 3D scan rendered from that photo's camera, fully shown from 3× (the web's `scan-zoom.js`). The sharpest level the
screen needs is loaded for the visible part; a coarser level fills its gaps. A cropped panel photo is read through its
crop. The tiles sit between the photo and the hold overlay in one frame, so the outlines stay on the holds through a
pinch. A guest, a wall without a scan view, or no connection leaves the plain photo. Decoded tiles are capped at 96 MB.

The long-press magnifier stands straight above the finger, always; it lies over everything on the screen
(`TopOfWindow`: a card's border, the buttons on the photo, the bars) and is cut off only by the screen's edge. For what lies at a
photo's edge, two fingers pull the photo away from it at any zoom (one finger while zoomed in), as far as the middle.

The magnifier turns 3D where the panel's camera fits the scan mesh (a face within 5 px): once the finger
rests 200 ms, the mesh around the spot (SceneKit, 400 mm around it) fades in inside the photo lens's ring, seen as the
photo's camera sees it; moving the finger tilts it (held at its limit, however far the finger goes) and the lens stays open until the
finger lifts; the page and the wall carousel hold still meanwhile. On a boulder its
marked holds are cast onto the mesh and tilt with it; the photo's marks go only once the 3D picture is in. The mesh and
texture stay loaded for 30 s after the lens closes.

On the wall view a tap on a hold outlines it and says its colour and how many boulders use it, as on the web
(`HoldTap`, ported from `hold-tap-hit.js`): what sits on it or overlaps it is outlined darker, the hold it sits on dashed.
A tap beside every hold takes it away. The tap waits for a second one, so a double tap only zooms; a press that showed the
magnifier picks nothing. The number is left out while it is not known: without the boulders, and on a wall with several photos
until its hold links were read (a hold in the overlap is on two photos, and a boulder names one). VoiceOver reads the picked hold as the photo's value.

The calls are hand-written in `ScanViewAPI.swift` until the generated client covers them. Debug launch arguments:
`-bwFixtureDir <folder of bwfx files>`, `-bwPanelZoom <zoom>`, `-bwPanelColumn <col>`, `-bwLensTilt <up>,<right>`.

## Requirements

- A current Xcode (the project was last upgraded with Xcode 27.2). No third-party dependencies; the Xcode project is checked in.
- iOS 26. The app is built for iPhone; an iPad runs it as an iPhone app. Capture needs a LiDAR iPhone (Pro models). On other devices and in the
  simulator Wall scan says so; the rest of the app works.

New Swift files are picked up from the folders automatically; the project file needs no edit.

## Build and test

```sh
scripts/build.sh              # unsigned compile check for simulator and device
scripts/test.sh               # unit tests on the iPhone 17 simulator (SIMULATOR="iPhone Air" picks another)
scripts/uitest.sh             # UI tests on fixture screens (SIMULATOR and ONLY select)
```

The shared Mac keeps one simulator for the tests, the iPhone 17. Whoever runs UI tests beside another run makes a
temporary one and deletes it afterwards:

```sh
xcrun simctl create "UI tests 2" "iPhone 17"
SIMULATOR="UI tests 2" scripts/uitest.sh
xcrun simctl delete "UI tests 2"
```

Among other things the tests cover depth sampling, the frame queue, the space and length limits, the manifest, depth
encoding, the video and package writer with its failure cases, the address handling, and sign-in:
PKCE (the RFC 7636 example), the callback checks, the key store (through an in-memory double of the
Keychain) and the API client's 401 handling.
AR sessions do not run in the simulator, so the ARKit and camera code is only checked on a device.

## Run on a device

1. Open `BlocwerkCompanion.xcodeproj` in Xcode and set `DEVELOPMENT_TEAM` in `Signing.xcconfig` to your own team (the file holds the author's team id; a bundle id of your own may be needed too).
2. Connect a LiDAR iPhone with Developer Mode on, select it and press Run. Signing is automatic; the first run registers the device with your team.

## Capturing a wall

Open *Tools > Wall scan > Start recording*. There is nothing to set up first. The tool opens on a
*How to scan* page (the four stages and how to move, each with a drawing); the camera starts after
it. It can be skipped once it has been read to the end, and opens again from the *?* button while
scanning.

**Stages.** A scan has four stages, shown at the top with Skip: (1) a far pass at 2.5–3 m (the found
wall fills in a neutral grey, never green; done after a minute of far filming once the area stops
growing, or two minutes), (2) close strips at 0.8–1.2 m, straight and then from about 30° to the
side (done at 75 % sharp, then 75 % green, of the main wall and overhangs), (3) special areas
(side walls, recesses, overhang undersides, named one at a time; done when less than 0.25 m² is
weak or 90 % is green), (4) a closing far pass (20 s of far filming, ending within 1 m of where the
scan started). Goals are in `Stages/StageGoals.swift`. The found wall area shows in m², with a
pulsing dot while new surface arrives. When nothing new comes for 5 s, the hint names one move
towards the nearest weak surface ("Nothing new from here: step left to the side wall"). Under
0.8 m the hint says step back.

1. **The wall.** Before and while recording, the mesh is split into planar regions and the wall
   is picked out of it (`Capture/Wall`): the large surfaces facing within ±100° of the wall's
   direction (the main wall, overhangs, side walls), the holds and volumes on them (pieces within
   0.6 m, facing the room), without the floor and mats (facing up, low), the ceiling (facing down
   at or above the wall's top) and clutter (further than 0.6 m from every wall surface, or small
   isolated pieces). Before recording the wall is tinted blue, so you see what will count.
2. **Record.** The wall is coloured as you film it, in 10 cm cells (surfels): red not seen,
   orange seen from one direction only, yellow seen from two directions but not sharply enough
   (or an overhang not yet seen from below), green: one sharp view (from 1.5 m or closer, 17 px/cm
   with the 1x camera at 4K, from a frame whose motion blur stays under 2 px) plus a second view
   at least 25° away from it. Cells facing down (overhangs, roofs) also need a view of their underside:
   from at least 20° below, or within 45° of their normal; cells less than 0.5 m above the floor
   are exempt. A view counts from 0.5 to 4 m and up to 70° off the surface, when the depth map
   agrees within 10 cm + 5 % (any LiDAR confidence). Where there is no room to step back (the
   walls of a narrow alcove), one sharp view is enough. On the real 15-minute recording (`ScanReplay`, below;
   not filmed in stages, and its close frames are soft from a locked focus the replay does not
   model) the main wall reaches 80 % green at the app's 1/500 s shutter, 73 % at the recorded 1/100 s.
   **Camera.** The shutter holds 1/500 s and ISO follows the wall's brightness (metered on the wall's part
   of the image, five times a second) from the format's lowest value up to 800; when that is still too dark the
   shutter lengthens up to 1/250 s, and only then does ISO rise up to 1600. Autofocus stays continuous (at
   close range the depth of field is a few centimetres); white balance locks when recording
   starts. Each change is an `exposure` event in `raw/events.jsonl`, the format's limits a
   `cameraFormat` event, and every frame records its ISO, shutter and lens position.
3. **Wall direction.** The largest vertical surface facing the camera is taken as the wall's
   direction a few seconds into recording (a quiet disc marks it); tap a surface to choose another.
   It orients the side walls, the strip and goes into the manifest as `referencePlane`.
4. **Pause / resume** closes the segment and starts a new one in the same package. Leaving the app,
   an interruption or a hot iPhone pause too. On return ARKit looks for the old origin for 20 s;
   if it is not found, the capture is saved as it is and a new one starts.
   When iOS' video writer gives up while recording, the recording goes on by itself: a second of
   frames is left out, then a new segment starts, and a note asks to film the last seconds again. After
   five failures in a row (each without ten good seconds before it) the recording stops. The codes
   are in `raw/events.jsonl` (`videoBroke`, `recordingFailed`). *Finish* completes such a package like an
   interrupted one: the broken piece keeps what was on disk, at most five seconds are lost.
5. **Finish** (suggested from 90 % green, "finish anyway" below) saves the mesh and closes the
   package; the summary offers the `.bwscan` export.

## Offline replay (debug builds and tests)

`ScanReplay` (`Capture/Replay`, debug only) runs the coverage and guidance logic over a recorded
package: its final mesh, and each frame that has depth with its pose and depth map; `skips`
taps Skip at given seconds. It reports the green share, hint counts and when each stage began. The tests run it on `TestFixtures/scan-replay-mini`, a small synthetic package made by
`swift scripts/make-replay-fixture.swift TestFixtures/scan-replay-mini`; no real scan goes into the
repository. The same files compile for macOS with `swiftc -DDEBUG` (they only need Foundation,
simd and ImageIO) for calibrating thresholds against a real package.

## Mock scan (simulator and debug builds)

In the simulator *Tools > Wall scan > Start mock scan* runs a **mock scan**: a synthetic home wall
(4 m × 3 m, a 30° overhang panel on the right, hold-like bumps, a mat floor) drawn by RealityKit
without AR, and a scripted camera path (under three minutes) sweeping it from the front, both
sides, low and high, up into the overhang and along its side walls. Its mesh appears as the
virtual camera sees it, like ARKit's. It drives the same capture screen, coverage helper and
recorder as a real capture; taps on the wall pick the wall direction.

It writes a real package with `synthetic: true`: 1280×720 HEVC video drawn by a small software
renderer from the virtual camera (plywood with a T-nut grid), depth and confidence from the
geometry, exact poses and intrinsics, the revealed mesh and a plausible exposure lock. Use it to
test the server upload. In debug builds on a LiDAR iPhone the capture screen has a *Mock scan*
button; in release builds it appears once *Profile > App settings > Settings > Developer > Mock scan* is on.

**A real wall model** can replace the synthetic wall: *Developer > Mock scene > Wall model*, with
the model folder given by `-mockModelPath <folder>` or `BLOCWERK_MOCK_MODEL`. The folder holds a
Blocwerk export: `model.json` (the wall-geometry model row; facet planes in millimetres, z up),
`textures.json` (facet textures with their facet-plane bounds) and `files/` (the JPEG textures
and PNG masks). Each textured facet is cut into 10 cm cells where its mask has surface and shown
with its texture; the camera path is planned from the facets (a wide pass, rows straight on and
turned, close-ups, the phone between 0.25 and 2.4 m) and filmed in portrait like a hand-held
capture: the recorded pose is the sensor's, the video stays landscape. **Model files never go
into the repository.**

Launch arguments script it, for example for screenshots (with a debug build):

```sh
xcrun simctl launch <device> me.zannagh.blocwerk.ios -instanceURL https://blocwerk.example \
  -bwInitialTab tools -bwOpenTool wall-scan -mockOpenRecorder YES \
  -mockAutoRecord YES -mockHoldAt 0.6 -mockSpeed 4
```

`-bwSkipScanGuide YES` skips the *How to scan* page, `-mockStage 3` skips ahead to that stage when
recording starts, `-mockHoldAfter 80` stops feeding frames after 80 s of the path,
`-mockOpenRecorder` opens the recorder, `-mockAutoRecord` starts recording, `-mockHoldAt 0.6`
stops feeding frames at 60 % green, `-mockAutoFinish` finishes at the end of the path,
`-mockOpenExport` opens the export sheet on the summary, `-mockSpeed` runs the path faster
(build with `SWIFT_OPTIMIZATION_LEVEL=-O` so the software renderer keeps up).

## Capture packages (`blocwerk-scan/1`)

A capture is **4K video** (ARKit's 4K video format, HEVC, 30 Mbit/s, so roughly 225 MB per
minute) plus the pose and intrinsics of every frame, depth ten times a second and the ARKit mesh.
There are no stills and the app picks no keyframes; that is the server's job. When recording
starts, white balance is locked (focus and exposure keep following the wall) and is released when recording stops.

Recording needs about 8 GB of free space to start (30 minutes at about 4.15 MB a second with depth,
plus the 500 MB floor). It stops by itself below 500 MB free or after 30 minutes of recorded time
(paused time does not count). There is no countdown: the capture screen shows a note only within
about 3 minutes of running out of space or time, or once the package passes 13 GiB (the server
takes about 14 GiB).

Each recording is a folder in the app's Documents, visible in the Files app under
*On My iPhone > Blocwerk > Scans*. It is exported as one `.bwscan` file (a zip with every entry
stored uncompressed, `manifest.json` first) through the share sheet (AirDrop, Files) from the
capture summary or from *Saved scans*; export checks there is room for the copy first.

```
Scans/<scanId>/
  manifest.json            schema "blocwerk-scan/1"
  video/seg0-000.mov       HEVC 3840x2160, native sensor orientation; a new piece every 60 s
  depth/f000000.png        raw scene depth (`sceneDepth`; manifest `depthSemantic`), 16-bit millimetres, 0 = no value (10 per second)
  confidence/f000000.png   depth confidence, 8-bit, 0 low to 2 high
  mesh/arkit.ply           ARKit mesh at the end, binary little-endian PLY, world metres, per-face class
```

The manifest follows the server's definition (`docs/scan-package.md` in the Blocwerk repository)
field for field: `schemaVersion`, `scanId`, `wallId` (left out until the app knows the wall),
`startedAt`, `app`, `device`, `video`, `exposureLock`, `wallBox` (the two floor ends and the top
above the first, ARKit world), `segments[]` with their `videos[]` pieces, `frames[]` (every video
frame: session time `t`, segment, column-major camera-to-world `pose`, intrinsics in pixels of the
video frame, `tracking`), `depth[]`, `mesh` and, once the recording is closed without errors,
`files[]` with size and SHA-256. A manifest without `files` is an incomplete recording. Optional fields the server
also takes: `wallBoxReach` (`frontMeters`, `backMeters`), `synthetic`, `coverage` (`percentGreen`,
`patchSizeMeters`, `bins`: patches seen per view bin), each segment's `exposureLock` with
`exposureLocked`, `whiteBalanceLocked` and `focusLocked`, and each frame's `camera` (lens position,
ISO, exposure duration, white-balance gains) to check that the lock held. Times are
seconds since the recording started (`ARFrame.timestamp` less the start's), in the manifest and in `raw/`; the
clock runs on through pauses. Packages of older builds count from the start of the iPhone. All segments of a package share one ARKit origin.

How depth pixels map onto the 16:9 video frame (the app assumes the video is the middle band of
the 4:3 depth map) is an assumption of the app; the server's `docs/scan-package.md` is the reference.

At a serious thermal state recording goes on and the mesh overlay is hidden; at a critical one the segment is
paused and saved. Leaving the Wall scan screen or the app also ends a recording.

If writing fails, or iOS gives too little background time to close a recording, what was written is
kept and the manifest says `complete: false`, with the reason in `error` where it could be saved.

A recording the app never closed (it ended while recording or paused) is finalised when *Saved
scans* opens: the frames come from the frame journal, the videos and depth maps from disk, the last
frames of a video that was cut off are left out, and the manifest gets `recovery` (`recoveredAt`, `reason`,
`meshMissing`, `framesFromJournal`, `framesDropped`). The list marks it "Recovered scan".

For every video piece the manifest lists exactly the frames a decoder gets out of it: the recovery counts the stored
frames (`VideoSamples`), not the track's length. A video holds the first frames listed for it, without a gap. Only a file
that was not closed (`VideoFileState`) may lack some, and only the last 7 s. In any other case (a file that cannot be
read at that moment, a count or times that do not fit) nothing is written and the next pass tries again. The lists from
before the recovery stay in the package's folder as hidden files (`RecoveryBackup`), which are neither uploaded nor
exported, until the instance has the scan or it is deleted. The number in a depth map's name is its frame's place in the whole
`frames` list, so when frames are left out before it, the map gets a new name (`depth/r1-f000012.png`, the same for
`confidence/`). Packages that builds up to 9 recovered with a frame too many are put right at launch and when *Saved
scans* opens (`PackageMender`), and before an upload starts. A right one is not written to, and neither is one whose
upload goes on.

## Hold scan

*Tools, Scan a hold* scans one hold and computes its 3D model on the iPhone. Nothing is sent to a server unless the scan is linked to a hold. The row shows for
everyone who is signed in, on an iPhone that can do it (`HoldScanView.canCapture`: LiDAR scanner and Object Capture). In
the simulator `-bwHoldScan YES` shows it. Administrators (`-bwProfileFixtures YES -bwProfileAdmin YES`) also see Apple's
guide on the wall and the times and numbers of a scan.

- **Loose on a table**: Apple's `ObjectCaptureSession` with its object box.
- **On the wall**: the app's own ARKit guide. A tap sets the wall plane (from the depth points round the tap) and a box in
  metres; pictures are taken by themselves from new directions, each with pose, lens and depth in files of its own.
- **On the wall, Apple's guide**: `ObjectCaptureSession` without the box (its area mode), to compare; for
  administrators only. Without camera places in its pictures the hold cannot be cut out, which is said before computing.

`PhotogrammetrySession` computes the model. It takes no camera poses, but it gives back its own; the app fits those to the
phone's (`SimilarityFit`), which carries the box and the plane into the model and gives it the phone's metres. The wall
plane is then found again in the computed points (`ModelWall`): the largest flat surface in the box that is nearly parallel
to the sensor's plane, at most 5 cm from it, and has nothing behind it, so never a volume or a flat hold. The sensor can be
3 cm off; above 2 cm the scan's numbers say by how much (`wallOffset`). The mesh is cut 3 to 12 mm above the wall, and only the connected piece
in the middle of the box is kept (`HoldCutter`), so neighbours go even when they reach into the box. Where no cut up to
8 mm frees the hold, what runs out of the box is cut off along a crease (`HoldSplitter`), which keeps the hold's back. Only
in a clear case: the line bends inward nearly everywhere, runs below 55 % of the hold's height, and no other crease of up to
1.5 times its length could be meant. What is left is the piece connected by edges round the middle, and it must not reach
the side of the box. Models of more than 25,000 triangles above the wall are not split, to bound the time. A hold with two
domes looks the same as a hold with a neighbour, so the shape with the cut-off part is kept too (`whole.usdz`), and the
climber changes between the two on the scan's page (`isSplit`, `keepsPart`). The shown one is what is shared and linked.
Without a split the cut goes higher, and above 5 mm the page says how much of the hold's back is missing (`HoldCutText`).
The limits rest on one real hold with two neighbours.

A hold cut out of its wall is written as one closed body (`HoldClosing`), which takes nothing from the measured surface.
The rim, the largest opening seen from the front that comes within 12.5 mm of the wall, gets a short wall down to the
wall's plane and a flat back on it; a part cut off along a crease is part of that rim, so its opening is closed the same
way. Every other opening (a bolt hole, which gets a floor at the height of the cut, or a gap of the computation) is
filled where it is with the triangles of the smallest area. The added faces are a second mesh, `Closing`, in the USDZ
and the last triangles of the GLB. They all show one spot of the hold's own picture in its main colour
(`HoldMainColour`), found in points spread over the surface. Where at least 15 % of them are clearly coloured in one
hue, it is the median of those of that group whose colour is nearly as strong as the strongest (`HoldPlasticColour`), so
chalk does not pale it; otherwise it is the geometric median of all but the darkest and brightest 15 %, coloured ones
counting more than grey ones. Both shapes of a split hold are closed. Sizes and triangle numbers are of the closed body,
so a hold is taller by the height of the cut. A mesh that cannot be closed soundly, also one where an added face would
pass through a measured one, stays as it was and the page says so. A loose hold is left as it is: it has no wall, and a
back would be a plate through a hold seen from all sides. Models of an older build are closed from their own files when
the scans are shown (`closeOlderModels`); a linked one is not sent again by itself.

A scan is a folder in `Documents/HoldScans`: `scan.json`, `times.txt`, `pictures/`, `hold.usdz` (the hold), `whole.usdz` (a split
hold with the cut-off part), `uncut.usdz`
(with the wall) and `checkpoint/` (Apple's progress, left out of an export and
deleted once the model is there). Each picture is complete on disk before the
next is taken, so a capture that ended early can still be computed. iOS stops the computation in the background; it is
not a failure, and the scan is the next one again when the app is back. The waiting
scans are kept in `line.json` and go on after a restart; the one being computed in front when the app ended does not, in
case it was the reason: it keeps its pictures, says so and waits for a tap. On iOS `PhotogrammetrySession` ends the app
when pictures are handed over one by one (the app's own guide) and a `checkpointDirectory` is set, which a Mac allows; so
only Apple's own pictures, read as a folder, get one. On an iPhone the app's own pictures go into the computation at
2016 x 1512 (`HoldSamples`) and at most 40 of them, spread evenly in the order they were taken: full size ones or 80 need
more memory than iOS may give an app. The saved pictures stay complete and full size, and a Mac computes with all of them. `scan.json` and `times.txt` hold the memory iOS gave the app and the most it used; after a
computation that ended the app only the first. A scan or a computation starts with at least 5 GB free. A wall scan does not start while a hold is computed. *Share* gives the
USDZ or the whole folder as a zip, which `tools/hold-model` computes on a Mac.

The list and the scan's page name two sizes (`HoldSizesText`): the model, and the pictures with everything else that
only serves another computation (`onlyForComputing`: pictures and depth, Apple's checkpoint, the uncut model). *Delete
the pictures* removes the latter from a finished scan that is not being computed or waiting. `scan.json` says
`picturesAway` first, so a deletion the app did not finish is finished when the scans are next read. Such a scan is not
computed again and not shared as a whole. That the pictures are not here is said by the record, never read from an empty
folder.

**Link to a hold** (app API 1.27.0) sends a finished model to a hold product (one hold of its set) on a wall whose holds
the reader may edit. `GLBWriter` makes it a small GLB (one mesh, one JPEG of 1024 pixels, at most 5 MB); the pictures
stay. The link is kept in `scan.json`. Linking elsewhere and *Unlink* take the old shape off the wall, unless somebody
else has replaced it since (the removal sends `If-Match`). A shape that cannot be removed stays listed with *Remove it*.
A shared scan leaves the link out of its `scan.json`. `-bwHoldScan YES -bwScanLinkSample YES` shows it in the simulator, with nothing sent.

## Releases

To ship your own build, use your team's profile and certificate. Enable HealthKit with background delivery, push and Sign in with Apple for your App ID. `scripts/archive.sh` makes an archive in `build/` with an ad-hoc signature that records the app's entitlements.

1. Check out the release commit with the release tags available locally. Run `scripts/version.sh` to print its version and `scripts/testflight.py next 0.3.0` (using that version) to get the next build number.
2. Set `VERSION` and `BUILD_NUMBER` when running `scripts/archive.sh`. They default to the calculated version and `1`. Run `scripts/upload-testflight.sh`, then use the printed pair with `scripts/testflight.py wait 0.3.0 1` and `scripts/testflight.py publish 0.3.0 1 FILE`.
3. After the first successful upload for that version, tag the exact archived commit by hand with `git tag -a v0.3.0 <commit> -m "Release 0.3.0"` and publish the tag with `git push origin v0.3.0`. Further builds of that version keep the tag and increment the build number.

## License

The companion app is licensed under the [GNU AGPL v3](LICENSE), like the Blocwerk server. The bundled fonts keep their own
SIL Open Font License 1.1 (see *Acknowledgements* above).

## Links from the web

The app opens an instance's `/join/…`, `/visit/…` and `/walls/…` links (the paths in the server's
`apple-app-site-association`). A wall or boulder opens on the Walls tab when this device is signed in to that
instance, and so do a wall's `/update` (the review of its update) and `/reports`, which notifications name; share links
and web-only pages open in the in-app browser. `/gyms/{g}`, its setting plan, `/gyms/{g}/sections/{s}` and
`/gyms/{g}/boulders/{b}` open the same way, from a link or a tapped notification (the association file of server
zannagh/blocwerk#1063 lists them; an older server's gym links open in the browser). The gym's other pages (adding and
editing, settings, reports, the map) stay on the web. A visitor link shows
the web landing page's
texts; *Start visit* uses `POST /api/v1/visit/{token}/start` with a claim kept per link (under the token's hash), and the
guest browses the wall read-only in a web view that holds only the visit cookie and stays on the instance.

iOS hands `https://blocwerk.app/…` links to the app through the entitlement
`com.apple.developer.associated-domains` (`applinks:blocwerk.app`, the official instance only; links of a self-hosted
instance keep opening in Safari). Debug builds open a link at launch with `-bwOpenLink <url>`. An invite is never
accepted by the link alone: the member confirms first.
