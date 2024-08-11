const { EMPTY_RESULT_ERROR,RAISE_EXCEPTION, UNIQUE_VIOLATION_ERROR, SQL_ERROR_CODE } = require('../errors');
const cartsModel = require('../models/carts');
const { PrismaClient, Prisma } = require('@prisma/client');

module.exports.addToCart = function (req, res) {
  const memberId = res.locals.member_id;
  const productId = req.body.product_id;
  const quantity = req.body.quantity;

  return cartsModel
    .createSingleItem(memberId, productId, quantity)
    .then(function (products) {
      console.log('Added to cart', products);
      return res.sendStatus(200);
    })
    .catch(function (error) {
      console.error(error);
      return res.status(400).json({ error: error.message });
    });
}

module.exports.getAllItemsInCart = function (req, res) {
  const member = res.locals.member_id;
  return cartsModel
    .getAllCartItems(member)
    .then(function (result) {
      return res.json(result);
    })
    .catch(function (error) {
      console.error(error);
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') { // EMPTY_RESULT_ERROR
          return res.status(404).json({ error: 'Cart is empty' });
        } else if (error.code === 'P2002') { // UNIQUE_VIOLATION_ERROR
          return res.status(400).json({ error: 'Duplicate item in cart' });
        } else {
          return res.status(400).json({ error: error.message });
        }
      } else {
        return res.status(500).json({ error: 'Internal Server Error' });
      }
    });
}

module.exports.updateCart = function (req, res) {
  const cartId = req.params.id;
  const memberId = res.locals.member_id;
  const productId = req.body.product_id;
  const quantity = req.body.quantity;

  return cartsModel
    .updateSingleCartItem(memberId, cartId, productId, quantity)
    .then(function (products) {
      console.log(products);
      console.log('update ok!');
      return res.status(200).json({ message: "updated!" });
    })
    .catch(function (error) {
      console.error(error);
      if (error.message === 'Cart item not found or does not belong to the logged in user') {
        res.status(401).json({ error: error.message });
      } else if (error.message === 'Product is not in the cart') {
        res.status(404).json({ error: 'Product not found in cart' });
      } else {
        res.status(500).json({ error: 'Internal Server Error' });
      }
    });
}

module.exports.deleteCartItem = function (req, res) {
  const member = res.locals.member_id;
  const productId = req.body.product_id;
  const cartId = req.params.id;

  return cartsModel
    .deleteSingleCartItem(member, cartId, productId)
    .then(function () {
      console.log('deleted ok!');
      return res.status(200).json({ message: 'deleted' });
    })
    .catch(function (error) {
      console.error(error);
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') { // EMPTY_RESULT_ERROR
          return res.status(404).json({ error: 'item is not found' });
        } else {
          return res.status(400).json({ error: error.message });
        }
      } else {
        return res.status(500).json({ error: 'Internal Server Error' });
      }
    });
}

module.exports.getCartSummary = function (req, res) {
  const member = res.locals.member_id;

  return cartsModel
    .getCartSummary(member)
    .then(function (result) { // Pass the result from the model function
      console.log('Cart summary:', result);
      return res.json(result); // Send the result as a JSON response
    })
    .catch(function (error) {
      console.error(error);
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') { // Handle the case where no cart is found
          return res.status(404).json({ error: 'Cart is empty' });
        } else {
          return res.status(400).json({ error: error.message });
        }
      } else {
        return res.status(500).json({ error: 'Internal Server Error' });
      }
    });
};

module.exports.updateMultipleItems = function (req, res) {
  const member = res.locals.member_id;
  const cartItem = req.body.cartItems;

  return cartsModel
    .updateMultipleCartItems(cartItem)
    .then(function (products) {
      console.log(products);
      console.log('update ok!');
      return res.status(200).json({ message: "updated!" });
    })
    .catch(function (error) {
      console.error(error);
      if (error.message === 'Some cart items were not found or do not match the provided product IDs.') {
        res.status(401).json({ error: error.message });
      } else if (!cartItem) {
        res.status(400).json({ error: 'Cart items are not proper.' });
      } else {
        res.status(500).json({ error: 'Internal Server Error' });
      }
    });
}

module.exports.deleteMultipleItems = function (req, res) {
  const member = res.locals.member_id;
  const cartItem = req.body.cartItems;

  return cartsModel
    .deleteMultipleCartItems(cartItem)
    .then(function () {
      console.log('deleted ok!');
      return res.status(200).json({ message: 'deleted' });
    })
    .catch(function (error) {
      console.error(error);
      if (error.message === 'One or more items are not found in the cart') {
        res.status(401).json({ error: error.message });
      } else {
        res.status(500).json({ error: 'Internal Server Error' });
      }
    })
}

module.exports.placeOrders = function (req, res) {
  const cartItemIds = req.body.cartItemIds;
  const member = res.locals.member_id;

  return cartsModel
    .checkOutCart(cartItemIds, member)
    .then(function (result) {
      console.log('Orders placed successfully');
      return res.status(201).json({ message: 'Orders placed successfully' });
    })
    .catch(function (error) {
      console.error(error);
      if (error instanceof RAISE_EXCEPTION) {

        return res.status(400).json({ error: error.message });
      }
      return res.status(500).json({ error: error.message });
    })
}

