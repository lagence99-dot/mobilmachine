( function () {
	'use strict';

	// Boutons « Copier » : presse-papiers, avec repli par sélection de texte.
	document.addEventListener( 'click', function ( e ) {
		var btn = e.target.closest( '.machina-copy' );
		if ( ! btn ) {
			return;
		}
		var text = btn.getAttribute( 'data-copy' );
		var label = btn.textContent;
		var done = function () {
			btn.classList.add( 'is-copied' );
			btn.textContent = 'Copié';
			setTimeout( function () {
				btn.classList.remove( 'is-copied' );
				btn.textContent = label;
			}, 1500 );
		};
		if ( navigator.clipboard && window.isSecureContext ) {
			navigator.clipboard.writeText( text ).then( done, fallback );
		} else {
			fallback();
		}
		function fallback() {
			var ta = document.createElement( 'textarea' );
			ta.value = text;
			ta.setAttribute( 'readonly', '' );
			ta.style.position = 'absolute';
			ta.style.left = '-9999px';
			document.body.appendChild( ta );
			ta.select();
			try {
				document.execCommand( 'copy' );
				done();
			} catch ( err ) {
				window.prompt( 'Copiez cette adresse :', text );
			}
			document.body.removeChild( ta );
		}
	} );

	// Onglet YouTube : construit l'adresse du flux à partir de la chaîne collée.
	var yt = document.getElementById( 'machina-yt' );
	var ytGo = document.getElementById( 'machina-yt-go' );
	if ( yt && ytGo ) {
		var build = function () {
			var v = yt.value.trim();
			var out = document.getElementById( 'machina-yt-out' );
			if ( ! v ) {
				out.hidden = true;
				return;
			}
			var base = yt.getAttribute( 'data-base' );
			var url = base + ( base.indexOf( '?' ) === -1 ? '?' : '&' ) + 'chaine=' + encodeURIComponent( v );
			out.querySelector( 'code' ).textContent = url;
			out.querySelector( '.machina-copy' ).setAttribute( 'data-copy', url );
			out.querySelector( 'a' ).setAttribute( 'href', url );
			out.hidden = false;
		};
		ytGo.addEventListener( 'click', build );
		yt.addEventListener( 'keydown', function ( e ) {
			if ( e.key === 'Enter' ) {
				e.preventDefault();
				build();
			}
		} );
	}

	// Filtre par nom dans les tableaux.
	var search = document.getElementById( 'machina-search' );
	if ( search ) {
		search.addEventListener( 'input', function () {
			var q = search.value.toLowerCase().normalize( 'NFD' ).replace( /[̀-ͯ]/g, '' ).trim();
			var rows = document.querySelectorAll( '.machina-table tbody tr' );
			var shown = 0;
			rows.forEach( function ( tr ) {
				var match = ! q || tr.getAttribute( 'data-name' ).indexOf( q ) !== -1;
				tr.hidden = ! match;
				if ( match ) {
					shown++;
				}
			} );
			var empty = document.querySelector( '.machina-empty' );
			if ( empty ) {
				empty.hidden = shown > 0;
			}
		} );
	}
} )();
