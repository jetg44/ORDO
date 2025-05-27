const express = require('express')
const router = express.Router()
const path = require('path')
const fs = require('fs')

// Book detail view
router.get('/', (req, res, next) => {
	console.log(req.query);
	
	if ('isbn' in req.query 
				&& req.app.locals.books.find(b => b.isbn === req.query.isbn) !== undefined) {
		
		let curbook = req.app.locals.books.find(function (b) {return b.isbn === req.query.isbn});

		fs.readFile(path.join(__dirname, '..', 'views', 'detail.html'), 'utf8', (err, page) => {
			if (err) {
				console.error(err);
				return;
			}

			page = page.replace('{%isbn%}', curbook.isbn)
			page = page.replace('{%title%}', curbook.title)
			page = page.replace('{%author%}', curbook.author)
			page = page.replace('{%description%}', curbook.description)

			res.setHeader('Content-Type', 'text/html')
			res.write(page)
			res.end();
		});
	} else {
		res.status(404).sendFile(path.join(__dirname, '..', 'views', '404.html'))
	}

})

// Show create book form
router.get('/create', (req, res) => {
	res.sendFile(path.join(__dirname, '..', 'views', 'create.html'))
})

// Add new book
router.post('/add', (req, res) => {
	const { isbn, title, author, description } = req.body
	
	// Check if book with ISBN already exists
	if (req.app.locals.books.find(b => b.isbn === isbn)) {
		res.status(400).send('Book with this ISBN already exists')
		return
	}
	
	// Add new book
	req.app.locals.books.push({ isbn, title, author, description })
	res.redirect('/')
})

// Delete book
router.get('/delete', (req, res) => {
	const { isbn } = req.query
	
	const bookIndex = req.app.locals.books.findIndex(b => b.isbn === isbn)
	if (bookIndex === -1) {
		res.status(404).send('Book not found')
		return
	}
	
	req.app.locals.books.splice(bookIndex, 1)
	res.redirect('/')
})

module.exports = router; 