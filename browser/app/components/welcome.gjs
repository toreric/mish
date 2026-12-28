//== Mish main component Welcome
//   'Welcome' is referenced in 'templates/applications.hbs'

//   NOTE: 'DialogSettings' ends this file
import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import t from 'ember-intl/helpers/t';
import { modifier } from 'ember-modifier';
import { cell } from 'ember-resources';
import { makeDialogDraggable } from 'dialog-draggable';
import { getPromiseState } from 'reactiveweb/get-promise-state';

import { Clock } from './clock';
// import { ButtonsLeft } from './buttons-left';
// import { ButtonsRight } from './buttons-right';
import { DialogAlert } from './dialog-alert';
import { DialogChoose } from './dialog-choose';
import { DialogFind } from './dialog-find';
// import { DialogFavorites } from './dialog-favorites'
import { DialogHelp } from './dialog-help';
// import { DialogInfo } from './dialog-info';
// import { DialogLogin } from './dialog-login';
import { DialogText } from './dialog-text';
// import { DialogTools } from './dialog-tools';
import { DialogXper } from './dialog-xper';
import Header from './header';
import { Language } from './language';
// import { MenuImage } from './menu-image';
import { ChooseAlbum } from './menu-image';
import { MenuMain } from './menu-main';
import { ViewMain } from './view-main';
import RefreshThis from './refresh-this';
import { Spinner } from './spinner';

import * as he from 'he';
// USE: <div title={{he.decode 'text'}}></div> ['he' = HTML entities]
// or  txt = he.decode('text')  or  txt = he.encode('text')

// The DialogSettings dialog is ending this code

const returnValue = cell(''); // Never used?
const LF = '\n';
const CRLF = '&#13;&#10;'; // May be used in 'title': the only mod.possible!
let BEEP = 0, POOP = 0;    // Mousedown beep and poopup
let LOGIN = 0; // Do(1) or don't(0) open login dialog initially

// NOTE: Here makeDialogDraggable() declares 'data-dialog-draggable'
// so it may be further referenced in child elements of any <dialog>
makeDialogDraggable();

// Detect various keys
document.addEventListener('keydown', (event) => {
  document.querySelector('body').classList.remove('bordered');

  if (event.ctrlKey) return;
  event.stopPropagation();
  var key = event.code;
    // console.log('Key ' + key + ' pressed');
  switch(key) {
    case 'Escape':  // Esc
        // console.log(event.target);
      if (document.querySelector('.nav_.toggleAuto').innerHTML === 'STOP')
        document.querySelector('.nav_.toggleAuto').click();
      resetBorders();
      for (let d of document.querySelectorAll('dialog')) {
        if (d.hasAttribute('open')) {
          if (d.id === 'dialogInfo') d.close();
          if (d.id === 'dialogUtil') d.close();
          if (d.id === 'dialogHelp') d.close();
          if (d.id === 'dialogTools') d.close();
          if (d.id === 'dialogFavorites') d.close();
        }
      }
      if (!document.getElementById('menuMain').style.display)
        document.getElementById('menuButton').click(); //close menu
      // The view image is displayed with its navigation buttons:
      if (!document.querySelector('div.nav_links').style.display)
        document.getElementById('go_back').click(); //close view image
      break;
    case 'ArrowLeft':  // <
      if (document.activeElement.nodeName === 'INPUT') break;
      if (document.activeElement.nodeName === 'TEXTAREA') break;
      document.querySelector('.nav_.prev').click();
      break;
    case 'ArrowRight':  // >
      if (document.activeElement.nodeName === 'INPUT') break;
      if (document.activeElement.nodeName === 'TEXTAREA') break;
      document.querySelector('.nav_.next').click();
      break;
    case 'KeyA':  // A
      if (document.activeElement.nodeName === 'INPUT') break;
      if (document.activeElement.nodeName === 'TEXTAREA') break;
      document.querySelector('.nav_.toggleAuto').click();
      break;
    case 'KeyF':  // F
      if (document.activeElement.nodeName === 'INPUT') break;
      if (document.activeElement.nodeName === 'TEXTAREA') break;
      event.preventDefault();
      document.getElementById('searchText').click();
      break;
    case 'F1': // F1
      toggleDialog('dialogHelp');
  }
});

var aud = new AudioContext();
// vol: 0 to 100, freq: Hz, duration: milliseconds
const beep  =  function(vol, freq, duration){
  let v = aud.createOscillator();
  let u = aud.createGain();
  v.connect(u);
  v.frequency.value = freq;
  v.type = "square";
  u.connect(aud.destination);
  u.gain.value = vol*0.01;
  v.start(aud.currentTime);
  v.stop(aud.currentTime + duration*0.001);
}

// ALL bubbling mousedowns are caught, even programmatical clicks!
// Important: ”document.body.” excludes SCROLLBARS, if any!
document.body.addEventListener('mousedown', async (event) => {
  document.querySelector('body').classList.remove('bordered');
    // console.log('event:', event);
    // console.log('target:', event.target.tagName);
  var tgt = event.target;
    // console.log('NODENAME = ' + tgt.nodeName);

  let current = event.target.closest('dialog');
  let outermostDialog = null;
  // Keep climbing up the DOM tree as long as there is a parent <dialog>
  while (current) {
    outermostDialog = current;
    current = current.parentElement ? current.parentElement.closest('dialog') : null;
  }
  if (outermostDialog) {
      // console.log('Outermost node = ' + outermostDialog.nodeName + '.' + outermostDialog.id);
    if (!outermostDialog?.open) return;
    const maxZ = [...document.querySelectorAll('dialog[open]')]
      .reduce((max, el) => {
        const z = parseInt(getComputedStyle(el).zIndex, 10);
        return Number.isNaN(z) ? max : Math.max(max, z);
      }, 10);
    outermostDialog.style.zIndex = maxZ + 1;
  };

  if (
    event.button !== 0 || // 0=left, 1=wheel, 2=right
    // Within these there should be no extra 'mousedown' action,
    // since there is rather another 'click' detection:
    tgt.closest('.menu_img_list') ||
    tgt.closest('.toggleNavInfo') ||
    tgt.closest('#link_show ul') ||
    tgt.closest('#smallButtons') ||
    tgt.closest('#smallButtons1') ||
    // tgt.closest('#upperButtons') ||
    tgt.closest('#link_texts') ||
    tgt.closest('.nav_links') ||
    tgt.closest('.tmpHeader') ||
    tgt.closest('.img_show') ||
    tgt.closest('#markShow') ||
    tgt.closest('.menu_img') ||
    tgt.closest('#do_mail') ||
    tgt.closest('dialog')
  ) { return; }
  resetBorders();

  // Close any open image menu
  let allist = document.querySelectorAll('.menu_img_list');
  for (let list of allist) list.style.display = 'none';

  // Detect closing click outside menuMain (tricky case!)
  var tmp0 = document.getElementById('menuButton');
  var tmp1 = document.getElementById('menuMain');
  if (
    tmp1.style.display !== 'none' &&
    tgt !== tmp0 &&
    tgt !== tmp1 &&
    !tmp0.contains(tgt) &&
    !tmp1.contains(tgt)
  ) tmp0.click();
  // Close the show image view, if open
  if (!document.querySelector('div.nav_links').style.display)
    document.getElementById('go_back').click();
  return;
});

// ALL bubbling mouseups should be caught
// Important: ”document.body.” excludes SCROLLBARS, if any!
document.body.addEventListener('mouseup', async (event) => {
  let tgt = event.target;
  let tgtid = tgt.id;
    // console.log('event:', event);
    // console.log('2target:', tgt.tagName);
  // event.stopPropagation();
  // beep 50% at 550 Hz in 100 ms
  if (BEEP) beep(50, 550, 100);
  if (POOP) { // The mouse click visual popup spinner
    let poop = document.getElementById('poop');
    poop.style.zIndex = 12000;
    poop.style.left = event.clientX - 50 + 'px';
    poop.style.top = event.clientY - 50 + 'px';
      // console.log('coordinates', event.clientX, event.clientY);
    poop.style.display = '';
    setTimeout(function() {
      poop.style.display = 'none';
    }, 250)
  }
  // This is to prevent closing dialogText, which is triggered from
  // some weird unknown reason at mouseup after dragging the dialog.
  // Thus it has to be reopened, and this will do it, just in case:
  if (tgtid === 'dialogText') {
    await new Promise (z => setTimeout (z, 6)); // welcome, mouseup
    tgt.show();
  }
  return;
});

// This disables browser page Ctrl+wheel zoom in the main window
// May else interfer with independent zooming of other windows
window.addEventListener('wheel', (e) => {
    if (e.ctrlKey) {
        e.preventDefault();
    }
}, { passive: false });

const resetBorders = () => { //this is a copy from common-storage (z)
  var minObj = document.querySelectorAll('.img_mini img.left-click');
  for (let min of minObj) {
    min.classList.remove('dotted');
  }
}
const toggleDialog = (dialogId, origPos) => { //a copy from common-storage (z)
  let diaObj = document.getElementById(dialogId);
  let what = 'closed ';
  if (diaObj.hasAttribute('open')) {
    diaObj.close();
  } else {
    what = 'opened ';
    if (origPos) diaObj.style.display = '';
    diaObj.show();
  }
  console.log('-"-: ' + what + dialogId);
}

class Welcome extends Component {
  @service('common-storage') z;
  @service intl;

  // Mish is initiated by getCred from the template via greet:
  greet = () => { getPromiseState(this.getCred()); } // avoid "obj" printout

  someFunction = (param) => {
      // this.z.loli(param, 'color:red');
    this.z.alertMess(param + ' is not avaliable');
  }

  get getAlbum() {
    return this.z.imdbRoot + this.z.imdbDir;
  }

  // To be executed only once before a user is defined with userStatus
  getCred = async () => {
      // this.z.loli('getCred count = ' + this.z.refreshTexts, 'color:yellow');
    if (this.z.refreshTexts) return; // First time if zero
    this.z.refreshTexts++ // this counter/trigger has another use later
    //await new Promise (z => setTimeout (z, 99)); // Allow userStatus to settle
    await new Promise (z => setTimeout (z, 2299)); // in getCred: with Vite 2026
    if (!this.z.userStatus) { // only once
      this.z.loli('getCred RUNNING', 'color:yellow')

      // Various settings
      this.z.displayNames = 'none'; // Hide image names
      this.z.initBrowser();         // Manipulate browser back-arrow
      this.z.imdbRoot = await this.z.execute('echo -n $IMDB_ROOT'); // Server environment
      if (this.z.imdbRoot === '""') this.z.imdbRoot = ''; // See the node-express script!
      await new Promise (z => setTimeout (z, 99)); // in getCred: before awakening

      // Read the build stamp files (nodestamp.txt may be initially missing) etc.
      this.z.aboutThis = 'Mish ' + await this.z.execute('cat buildstamp.txt') + ' ' + await this.z.execute('cat nodestamp.txt') + ' and Glimmer by Ember<br>' + await this.z.execute('head -n1 LICENSE.txt');

      // Set a guest user and corresponding allowances
      let allowances = await this.z.getCredentials('Get allowances');
        // console.log(allowances); // this is the text table of rights
      this.z.allowances = allowances;

      // Check login cookie (e.g. change user first/early) [2],
      // and set maxWarning from its cookie value, if any [3].
      // The [0] and [1] cookies are temporary and thus always '0'.
      if (this.z.getCookie('mish_sett')) {
        let sets = this.z.getCookie('mish_sett').split(',');
        if (Number(sets[2])) {
          this.z.openModalDialog('dialogLogin');
          document.getElementById('setLogin').checked = true;
        } else {
          document.getElementById('setLogin').checked = false;
        }
        if (sets[3]) {
          this.z.maxWarning = Number(sets[3]);
        }
      }

      // Language cookie
      let lng = this.z.getCookie('mish_lang');
      await new Promise (z => setTimeout (z, 99)); // Needed sometimes
      if (lng) {
        // A lot of trial-and-error came to that the simplest way to
        // initiate the right user name language are these two lines:
        document.querySelector('span.langflags.en-us').click();
        document.querySelector('span.langflags.' + lng).click();
      }
      this.z.intlCodeCurr = lng;
      // Each language must define it's picFound name, initially.
      // However, at a subsequent language change, the picFound name will not change.
      this.z.picFound = this.z.picFoundBaseName + '.' + this.z.RID;

      // Background cookie
      if (this.z.getCookie('mish_bkgr') === 'dark') {
        this.z.bkgrColor = '#111';
        this.z.textColor = '#fff';
        this.z.subColor = '#aef';
        document.querySelector('#dark_light').classList.remove('darkbkg');
      } else {
      // if (this.z.getCookie('mish_bkgr') === 'light') {
        this.z.bkgrColor = '#cbcbcb';
        this.z.textColor = '#111';
        this.z.subColor = '#146';
        document.querySelector('#dark_light').classList.add('darkbkg');
      }
      document.querySelector('body').style.background = this.z.bkgrColor;
      document.querySelector('body').style.color = this.z.textColor;

      // NOTE: Language should be set before getCredentials()
      // Get all recorded user statuses and their allowances + passwordless users
      let cred = (await this.z.getCredentials('Get user name')).split(LF);
      this.z.userStatus = cred[1];
      this.z.allowvalue = cred[2];
      this.z.freeUsers = cred[3];
      this.z.imdbRoot = cred[4]; // Non-empty if defined at server startup
        // this.z.loli('imdbRoot = ' + this.z.imdbRoot, 'color:red');
      this.z.allowFunc(); // SET ALLOWANCES PATTERN important!

      // Get album-collection-qualified directories
      let roots = await this.z.getAlbumRoots();
        // this.z.loli('roots\n' + roots, 'color:red');
      this.z.imdbRoots = roots.split(LF);
    }
    // Now check if the album root is already chosen and if so,
    // ensure it belongs to the options in its select statement:
    if (this.z.imdbRoot && this.z.imdbRoots.indexOf(this.z.imdbRoot) > -1) {
      await new Promise (z => setTimeout (z, 22));
      let selEl = document.getElementById('rootSel');
      selEl.value = this.z.imdbRoot;
      await new Promise (z => setTimeout (z, 88));
      selEl.dispatchEvent(new Event('change'));
      await new Promise (z => setTimeout (z, 888));
    } else {
      this.z.openMainMenu();
    }
    // HERE MORE INITIAL ACTIONS may be added as last line(s)
  }

  goHome = () => {
    return he.decode(this.intl.t('home')); // allows &nbsp;
  }
  mainHome = () => {
    return he.decode(this.intl.t('homemain')); // allows &nbsp;
  }

  toggleBackg = () => {
    if (this.z.bkgrColor === '#cbcbcb') {
      this.z.bkgrColor = '#111';
      this.z.textColor = '#fff';
      this.z.subColor = '#aef';
      this.z.setCookie('mish_bkgr', 'dark');
      document.querySelector('#dark_light').classList.remove('darkbkg');
      this.z.loli('set dark background');
    } else {
      this.z.bkgrColor = '#cbcbcb';
      this.z.textColor = '#111';
      this.z.subColor = '#146';
      this.z.setCookie('mish_bkgr', 'light');
      document.querySelector('#dark_light').classList.add('darkbkg');
      this.z.loli('set light background');
    }
    document.querySelector('body').style.background = this.z.bkgrColor;
    document.querySelector('body').style.color = this.z.textColor;
  }


}

export default class extends Welcome {
  <template>

    <div id='highUp'></div>
    <RefreshThis @for={{this.z.refreshTexts}}>
      {{!-- The mouse click visual popup spinner --}}
      <div id="poop" style="position:fixed;display:none;left:0;top:0;width:100px;height:100px;background-image:url(/images/spinner.svg)"></div>
    </RefreshThis>

    <div id="upperButtons" style="position:relative;top:0;left:0;width:100%;padding-top:0.5rem">

      <div style="display:flex;justify-content:space-between;margin:0 0.75rem 0 4rem">

        <span>
          <Language />

          <button id="dark_light" style="line-height:0.65rem;margin-left:0.1rem" type="button" title-2="{{t 'button.backgtitle'}}: {{t 'dark'}}/{{t 'light'}}" {{on 'click' (fn this.toggleBackg)}}>&nbsp;</button>

          <b style="font-size:106%;margin-top:0.35rem;display:inline-block">
            {{t "header"}}
          </b>&nbsp;&nbsp;
        </span>

        <span style="margin-top:0.25rem">

          {{#if this.z.allow.deleteImg}}
            {{!-- Open an experimental/test dialog --}}
            <button type="button" title="Xperimental" style="background:transparent;height:1.1rem;border:0.5px solid #909;border-radius:50%" {{on 'click' (fn this.z.toggleDialog 'dialogXper')}}>&nbsp;&nbsp;</button>
          {{/if}}

          <span id="loggedInUser">
            {{!-- Open the Settings dialog --}}
            {{#if this.z.allow.textEdit}}
              <button type="button" style="background:url(/images/settings.png) center 0/1.13rem no-repeat;border:0" title-2="{{t 'settings'}}" {{on 'click' (fn this.z.toggleDialog 'dialogSettings')}}> &nbsp; &nbsp;</button>
            {{/if}}

            {{!-- Open the Login and Rights dialog --}}
            <button type="button" style="background:url(/images/lawyer.png) center -0.125rem/1.6rem no-repeat;border:0;border-radius:0" title-2="{{t 'button.optchuser'}}" {{on 'click' (fn this.z.openModalDialog 'dialogLogin' 0)}}> &nbsp; &nbsp;</button>

            {{!-- Present who's logged in with rights --}}
            {{t 'loggedIn'}}: <b>{{this.z.userName}}</b>
            {{t 'with'}} {{t 'rightsleft'}} [{{this.z.userStatus}}]{{t 'rightsright'}}&nbsp;&nbsp;
          </span>

        </span>

      </div>

      <div class="" style="display:flex;justify-content:space-between;margin:0.2rem 0.75rem 0.4rem 4rem">

        {{#if this.z.imdbRoot}}
          {{#if this.z.imdbDir}}
            {{!-- Link to the “home“ location = album root = collection --}}
            <span style="opacity:0.6">
              <a style="text-decoration:underline" {{on 'click' (fn this.z.openAlbum 0)}}>
                <span style="font:small-caps bold 0.9rem sans-serif">{{this.goHome}}</span>
                <b>{{this.z.imdbRoot}}</b>
              </a>
            </span>
          {{else}}
            {{!-- State that this is the “home“ location --}}
            <span style="opacity:0.6">
              <b>{{this.z.imdbRoot}} <span style="font:small-caps bold 0.9rem sans-serif">{{this.mainHome}}</span></b>
            </span>
          {{/if}}
        {{else}}
          {{!-- State that no collection yet selected --}}
          <span>
            {{t 'noCollSelected'}}
          </span>
        {{/if}}
        <span>&nbsp;</span>

        {{!-- Display the current time --}}
        <div style="display:inline-block;font-size:85%">{{t 'time.text'}}&nbsp;<Clock @locale={{this.z.intlCodeCurr}} />&nbsp;&nbsp;</div>

        {{!-- NOTE: This extra commented-out  link is for emergency only if the
        browser's back arrow fails due to problems in the initBrowser-goBack
        cooperation in the CommonStorage service:
        <a {{on 'click' (fn this.z.goBack)}}>&nbsp;&lt;- go back&nbsp;</a> --}}

      </div>

    </div>

    {{!-- <ButtonsLeft /> included in ViewMain --}}
    <MenuMain />
    <ChooseAlbum />
    {{!-- <MenuImage /> included in ViewMain --}}
    {{!-- <ButtonsRight /> included in ViewMain --}}
    <Header />
    <ViewMain />

    <div id='lowDown'></div>
    <p style="font:small-caps 0.9rem sans-serif;color:#ff1493;text-align:center">
      {{this.z.edgeImage}}
    </p>

    <p class="footer" style="text-align:center;font:77% sans-serif">
      {{{this.z.aboutThis}}}
      <br>

      <a id="do_mail" style="font-size:2rem;margin:0" class="smBu" title={{t 'buttons.left.mail'}} {{on 'click' (fn this.someFunction 'doMail')}} src="/images/mail.svg"></a>

      <a id="netMeeting" class="smBu" title={{t 'buttons.left.meet'}}
      href="https://meet.jit.si/Minnenfr%C3%A5nS%C3%A4var%C3%A5dalenochHolm%C3%B6n" target="jitsi_window" draggable="false" ondragstart="return false" style="font-size:1.85rem;margin:0;padding:0 0.4rem 0.3rem 0.2rem">▣</a>

    </p>

    {{!-- <DialogLogin /> included in ViewMain --}}
    <DialogText />
    {{!-- <DialogFavorites /> included in DialogTools --}}
    <DialogFind />
    <DialogHelp />
    {{!-- <DialogInfo /> included in ViewMain --}}
    <DialogAlert />
    <DialogChoose />
    <DialogXper @content={{this.getAlbum}} />
    {{!-- <DialogTools /> included in ViewMain --}}
    <DialogSettings />
    <Spinner />

    {{!-- Initiate Mish: --}}
    {{this.greet}}
  </template>;
}

export class DialogSettings extends Component {
  @service('common-storage') z;
  @service intl;

  // Detect closing Esc key
  detectEscClose = (e) => {
    e.stopPropagation();
    if (e.code === 'Escape') { // Esc key
      if (document.getElementById('dialogSettings').open) this.z.closeDialog('dialogSettings');
    }
  }

  // Settings cookie: 0 show mouse, 1 mouse beep, 2 login first, 3 maxWarning
  // comma separated, for example '0,0,1,120'
  detectCheckbox = (e) => {
    const elCheckbox = e.target.closest('input[type="checkbox"]');
    if (!elCheckbox) return; // Not a checkbox element
      // this.z.loli(`${elCheckbox.id} ${elCheckbox.checked}`, 'color:red');
    let cboxes = document.querySelectorAll('#dialogSettings input[type="checkbox"]');
    for (let cbs of cboxes) {
      switch(cbs.id) {
        case 'setPoop':
          if (cbs.checked) POOP = 1; // Keydown, poop on (temporary visual mouse popup)
          else POOP = 0; break;
        case 'setBeep':
          if (cbs.checked) BEEP = 1; // Keydown, beep on (temporary mouse beep)
          else BEEP = 0; break;
        case 'setLogin':
          if (cbs.checked) LOGIN = 1; // Keydown, login as a first offer
          else LOGIN = 0; break;
      }
      this.z.setCookie('mish_sett', '0,0,' + LOGIN + ',' + this.z.maxWarning);
    }
  }

  get zPicFound() {
    return this.z.picFoundBaseName.replace(/[§_]/g, ' ');
  }

  handleKeyDown = (event) => {
    if (event.key === 'Enter') {
      this.setMaxWarning(event);
      event.target.blur();
    }
  };

  get minv() { return 50 }  // This is where minimum of maxWarning is set
  get maxv() { return 300 } // This is where maximum of maxWarning is set
  // The default value 100 is set in common-storage.js (z)

  // Change maxWarning in the settings cookie
  setMaxWarning = (event) => {
    let value = Number(event.target.value);
    if (value < this.minv) { value = this.minv; }
    if (value > this.maxv) { value = this.maxv; }
    this.z.maxWarning = value;
    event.target.value = value;
    let sets = this.z.getCookie('mish_sett').split(',');
    if (!sets) sets = [''];
    sets[3] = this.z.maxWarning;
    this.z.setCookie('mish_sett', sets.join(','));
    document.querySelector('footer button').focus();
    this.z.loli('maxWarning set to ' + this.z.maxWarning, 'color:pink');
  }

  get loginSet() {
    if (Number(this.z.getCookie('mish_sett').split(',')[2])) return true;
    else return false;
  }

  <template>
    <dialog id="dialogSettings" {{on 'keydown' this.detectEscClose}}>
      <header data-dialog-draggable>
        <div style="width:99%">
          <p><b>{{t 'settingsGeneral'}}</b></p>
        </div>
        <div>
          <button class="close" type="button" {{on 'click' (fn this.z.closeDialog 'dialogSettings')}}>×</button>
        </div>
      </header>
      {{!-- <main style="text-align:center" style="text-align:center;min-height:10rem"> --}}
      <main style="padding:0 0.75rem;max-height:24rem" width="99%">

        <div style="padding:0.5rem 0;line-height:1.4rem">

          {{t 'write.set0'}}:<br>
          <div class="glue" style="margin-top:0.5rem">
            <input id="setPoop" name="settings" type="checkbox" {{on 'click' this.detectCheckbox}}>
            <label for="setPoop"> &nbsp;{{t 'write.setPoop'}}</label>
          </div>
          <div class="glue">
            <input id="setBeep" name="settings" type="checkbox" {{on 'click' this.detectCheckbox}}>
            <label for="setBeep"> &nbsp;{{t 'write.setBeep'}}</label>
          </div>
          <div class="glue">
            {{#if this.checked}}
              <input id="setLogin" name="settings" type="checkbox" checked {{on 'click' this.detectCheckbox}}>
            {{else}}
              <input id="setLogin" name="settings" type="checkbox" {{on 'click' this.detectCheckbox}}>
            {{/if}}
            <label for="setLogin"> &nbsp;{{t 'write.setLogin'}}</label>
          </div>

          <div style="display:inline-block;margin-top:0.5rem" title-3="{{t 'select.value'}} 50–300">
            {{t 'recommended'}}:&nbsp;
            <input class="threedig" min={{this.minv}} max={{this.maxv}} value={{this.z.maxWarning}} type="number" {{on "keydown" this.handleKeyDown}} {{on "blur" this.setMaxWarning}} />
            <br>(= {{t 'maxfor'}} <b title-1={{t 'write.tmpAlb'}}>{{this.zPicFound}}</b>, {{{t 'changeWithReason'}}})
          </div>
          <br><br>

        </div>

      </main>
      <footer data-dialog-draggable>
        <button type="button" {{on 'click' (fn this.z.closeDialog 'dialogSettings')}}>{{t 'button.close'}}</button>&nbsp;
      </footer>
    </dialog>
  </template>

}
