//== Mish favorites dialog

import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import t from 'ember-intl/helpers/t';
import RefreshThis from './refresh-this';
import { use } from 'ember-resources';
import { resource } from 'ember-resources';
import { htmlSafe } from '@ember/template';
import { getPromiseState } from 'reactiveweb/get-promise-state';

const LF = '\n';   // Line Feed == New Line
const BR = '<br>'; // HTML line break
const BLUE = '\x1b[1;34m'; // Bright blue
const RED  = '\x1b[1;31m'; // Red
const RSET = '\x1b[0m';    // Reset

export class DialogFavorites extends Component {
  @service('common-storage') z;
  @service intl;

  @tracked first = true;
  @tracked nameArr = '';
  @tracked realArr;
  @tracked indices = [];
  @tracked items = [];
  @tracked tb = 1;

  // This the main reset nameArr/realArr function and the view has priority 1:
  resetArr = () => {
    const textEl = document.getElementById('favText');
    const countEl = document.getElementById('favCount');
    if (textEl) {
      this.nameArr = textEl.value;
      if (this.nameArr) {
        this.nameArr = this.nameArr.replace(/\n\n*/g, LF).trim();
        this.realArr = this.nameArr.split(LF);
        let tmp = ''
        for (let i=0;i<this.realArr.length;i++) {
          this.realArr[i] = this.realArr[i].replace(/ /g, ''); // Blanks not allowed
          tmp += LF + i;
        }
        this.nameArr = this.realArr.join(LF);
        textEl.value = this.nameArr; // The <textarea> content
          // this.z.loli('nameArr:\n' + this.nameArr, 'color:yellow');
        countEl.value = tmp.slice(1); // The counter column besides the <textarea>
        this.z.setCookie('mish_favorites', this.realArr.join(','));
      } else {
        this.realArr = this.z.getCookie('mish_favorites').split(',');
        this.nameArr = this.realArr.join(LF).trim();
        this.realArr = this.nameArr.split(LF);
        textEl.value = this.nameArr; // The <textarea> content
          // this.z.loli('nameArr:\n' + this.nameArr, 'color:yellow');
        let tmp = ''
        for (let i=0;i<this.realArr.length;i++) {
          tmp += LF + i;
        }
        countEl.value = tmp.slice(1); // The counter column besides the <textarea>
      }
    }
    this.tb = this.tb > 0 ? 0 : countEl.value.length-1;
    countEl.setSelectionRange(this.tb, this.tb);
    countEl.scrollTop = 0; // scroll up
      console.log('countEl.value = ' + countEl.value.replace(/\n/g, ','));
    // textEl.scrollTop = textEl.scrollHeight; // next line is equivalent
    // textEl.scroll(0, textEl.scrollHeight); // with textEl.scroll()
    textEl.focus();
  }

  // This is the auto-add-from-thumbnails function:
  addImages = () => {
    if (this.z.picIndex > -1) this.z.toggleMenuImg(0);
    this.indices = [];
    this.items = [];
    let toAdd = '';
    const textEl = document.getElementById('favText');
    const countEl = document.getElementById('favCount');

    let marked = document.querySelectorAll('.img_mini.selected ');
    if(!marked.length || !this.z.numMarked) {
      textEl.scrollTop = textEl.scrollHeight; // scroll down
      // textEl.scrollTop = 0; // scroll up
      textEl.focus();
      this.z.alertMess(this.intl.t('noneMarked'), 1.5);
      return
    } else {
      // The show image is auto-marked like its thumbnail.
      // The show image MAY be made visible AND MAY be one of the
      // marked images, thus ensure it also is marked OFF (false):
      document.getElementById('markShow').className = 'markFalseShow';

      for (let pic of marked) {
        this.z.markOff(pic);
        let pis1 = pic.id.slice(1);
        // Remove the leading / and compare with picFound;
        // then if picFound, remove trailing dot + 4 random characters:
        if (this.z.imdbDir.slice(1) === this.z.picFound)
           pis1 = pis1.replace(/\.[^.]{4}$/, '');
        toAdd += LF + pis1;
      }
      this.z.countNumbers();
    }
    this.nameArr = this.nameArr + toAdd;
    this.nameArr = this.nameArr.trim();
    this.realArr = this.nameArr.split(LF);
    textEl.value = this.nameArr; // The <textarea> content
    let tmp = ''
    for (let i=0;i<this.realArr.length;i++) {
      tmp += LF + i;
    }
    countEl.value = tmp.slice(1); // The line count column besides the <textarea>
      // console.log('realArr:', this.realArr);
    this.resetArr();
  }

  showFavorites = async () => {
    let pifopath = this.z.imdbPath + '/' + this.z.picFound; // The path to picFound
    // Clean up picFound:
    await this.z.execute('rm -rf ' + pifopath + '/*');
    await this.z.execute('touch ' + pifopath + '/.imdb');
    await this.z.execute('touch ' + pifopath + '/_imdb_order.txt');
    // search for the favorite image names
    let sWhr = [false, false, false, false, true];
    // Simultaneously, will we find duplicate names, if any?
    // let data = await this.z.searchText(this.nameArr.replace(/\n/g, ' '), false, sWhr, -1);
    // NO! WE WON'T! WHY DON'T WE FIND DUPLICATE NAMES? Since all was built on UNIQUE image
    // names! It IS allowed to have equal names in different subalbums, but there is no way
    // to distinguish their difference, but then 'showFavorites' will fail!

    // if first line is header, put it into infoHeader for use in picFound:
    if (this.realArr[0][0] === '#') this.z.infoHeader = this.realArr[0];

    // Search the database (find each unique image name).
    // Then random-rename and create links for picFound as well as build
    // _imdb_order for picFound in the order of realArr (favorite's order),
    // which means that even duplicates are allowed in the favorites list:
    let data = await this.z.searchText(this.nameArr.replace(/\n/g, ' '), false, sWhr, 1);
    let paths = data.trim().split('\n');
    let fnames = []; // file names
    let inames = []; // image names
    let linkfroms = []; // links for
      // console.log(paths);
    for (let i=0; i<paths.length; i++) {
      let linkfrom = '../' + paths[i].replace(/^[^/]*\//, ''); // relative path in picFound
      linkfroms.push(linkfrom);
      let fname = paths[i].replace(/^.*\/([^/]+$)/, '$1'); // clean from directories
      fnames.push(fname);
      let iname = fname.replace(/\.[^./]*$/,''); // image name
      inames.push(iname);
    }
    for (let i=0; i<this.realArr.length; i++) {
      // Make a four character random 'intrusion' at the end of the file name
      if (this.realArr[i][0] !== '#') {
        let k = inames.indexOf(this.realArr[i]);
          // this.z.loli(inames);
          // console.log(fnames)
          // this.z.loli(this.realArr[i]);
          // this.z.loli(k);
        let fname = fnames[k];
        fname = this.z.addRandom(fname);
        let iname = fname.replace(/\.[^./]*$/, ''); // image name without .extension
        let linkto = pifopath + '/' + fname; // absolute path to picFound
        // Create a link to this image
        let command = 'ln -sf ' + linkfroms[k] + ' ' + linkto;
        await this.z.execute(command);
        await this.z.execute('echo ' + iname + ',0,0' + ' >> ' + pifopath + '/_imdb_order.txt');
      }
    }

    this.z.closeDialog('dialogFavorites');
    await this.z.openAlbum(this.z.picFoundIndex);
  }

  initLoadImages = () => { getPromiseState(this.loadImages()); } // avoid "obj" printout
  // Also set the scroll event listeners syncronizing line numbers with image names
  loadImages = async () => { // to be called once from the template
    if (this.first) {
      this.first = false;
      this.realArr = this.z.getCookie('mish_favorites').split(',');
      this.nameArr = this.realArr.join(LF).trim();
      const textEl = document.getElementById('favText');
      const countEl = document.getElementById('favCount');
      if (textEl) {
        textEl.addEventListener('scroll', () => {
          countEl.scrollTop = textEl.scrollTop; // syncronizing 1,2
        });
        countEl.addEventListener('scroll', () => {
          textEl.scrollTop = countEl.scrollTop; // syncronizing 2,1
        });
        textEl.value = this.nameArr; // The <textarea> content
        let tmp = ''
        for (let i=0;i<this.realArr.length;i++) {
          tmp += LF + i;
        }
        // Remove first LF from the counter column besides the <textarea>
        countEl.value = tmp.slice(1);
        // textEl.scrollTop = textEl.scrollHeight; // scroll to bottom
        countEl.scrollTop = 0; // scroll to top
      }
    } else return;
  }

  <template>
    <dialog id="dialogFavorites" style="width:min(calc(100vw - 2rem),auto);max-width:480px;z-index:16;transform:none" {{this.listenInput}}>
      <header data-dialog-draggable>
        <p>&nbsp;</p>
        <p>{{t 'write.tool9'}}</p>
        <button class="close" type="button" {{on 'click' (fn this.z.closeDialog 'dialogFavorites')}}>×</button>
      </header>

      <main style="padding:0.75rem 0.75rem 0.75rem 0;min-height:14rem">

        <div style="width:auto;height:auto;display:flex">
          <textarea id="favCount" class="counts" name="counts" placeholder="0" rows="18" cols="4" style="border:none;background:#ccc;text-align:right;padding-right:0.35rem;width:2rem;margin-top:-1px"></textarea>
          <textarea id="favText" class="favorites" name="favorites" placeholder="Skriv in favoriter = bildnamn" rows="18" cols="48" autofocus></textarea>
          {{!-- <textarea id="favText" class="favorites" name="favorites" placeholder="Skriv in favoriter = bildnamn" rows="18" cols="48" autofocus {{on 'change' this.resetArr}}></textarea> --}}
        </div>

      </main>
      {{this.initLoadImages}}

      <footer data-dialog-draggable style="display:block;text-align:center">
        {{t 'numMarked'}}: {{this.z.numMarked}}<br>
        <button type="button" {{on 'click' (fn this.resetArr)}}>{{t 'button.listFavorites'}}</button>
        <button type="button" {{on 'click' (fn this.addImages)}}>{{t 'button.add'}}</button>
        <button type="button" {{on 'click' (fn this.showFavorites)}}>{{t 'button.show'}}</button>
        <button type="button" {{on 'click' (fn this.z.closeDialog 'dialogFavorites')}}>{{t 'button.close'}}</button>
      </footer>
    </dialog>
  </template>

}
