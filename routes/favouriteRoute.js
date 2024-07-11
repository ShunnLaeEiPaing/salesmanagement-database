const express = require('express');
const favouriteController = require('../controllers/favouritesController');
const jwtMiddleware = require('../middleware/jwtMiddleware');

const router = express.Router();

router.use(jwtMiddleware.verifyToken);

router.post('/create',favouriteController.addToFavourite);
router.put('/update/:id',favouriteController.updateFav);
router.delete('/delete/:id',favouriteController.deleteFav);
router.get('/retrieve',favouriteController.getAllfavs);
router.get('/get/:id',favouriteController.getSinglefav);
router.get('/mostfav',favouriteController.mostFavCount);

module.exports = router;