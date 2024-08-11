const express = require('express');
const cartController = require('../controllers/cartsController');
const jwtMiddleware = require('../middleware/jwtMiddleware');

const router = express.Router();

// All routes in this file will use the jwtMiddleware to verify the token and check if the user is an admin.
// Here the jwtMiddleware is applied at the router level to apply to all routes in this file
// But you can also apply the jwtMiddleware to individual routes
// router.use(jwtMiddleware.verifyToken, jwtMiddleware.verifyIsAdmin);

router.use(jwtMiddleware.verifyToken);

router.post('/create',cartController.addToCart);
router.put('/update/:id',cartController.updateCart);
router.delete('/delete/:id',cartController.deleteCartItem);
router.get('',cartController.getAllItemsInCart);
router.get('/cartSummary',cartController.getCartSummary);
router.put('/multipleUpdate',cartController.updateMultipleItems);
router.delete('/multipleDelete',cartController.deleteMultipleItems);
router.post('/checkout',cartController.placeOrders);



module.exports = router;