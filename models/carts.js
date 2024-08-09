const { query } = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR } = require('../errors');

const { PrismaClient, Prisma } = require('@prisma/client');
const prisma = new PrismaClient();

module.exports.createSingleItem = function createSingleItem(memberId, productId, quantity) {
    return prisma.cart.create({
        data: {
            memberId: memberId,
            productId: productId,
            quantity: parseInt(quantity)
        }
    }).then(function (cartItem) {
        return cartItem;
    }).catch(function (error) {
        if (error instanceof Prisma.PrismaClientKnownRequestError) {
            if (error.code === 'P2002') {
                throw new Error(`The cart item for member ${memberId} and product ${productId} already exists`);
            }
        }
        throw error;
    })
}

module.exports.createMultipleCartItems = function createMultipleCartItems(memberId, products) {
    return prisma.cart.createMany({
        data: products.map(function (product) {
            return {
                memberId: memberId,
                productId: product.id,
                quantity: parseInt(product.quantity)
            }
        }).then(function (cartItems) {
            return cartItems;
        }).catch(function (error) {
            if (error instanceof Prisma.PrismaClientKnownRequestError) {
                if (error.code === 'P2002') {
                    throw new Error(`One or more cart items already exist`);
                }
            }
        })
    })
}

module.exports.updateSingleCartItem = function updateSingleCartItem(cartItemId, productId, quantity) {
    return prisma.cart.update({
      where: {
        id: cartItemId,
        productId: productId
      },
      data: {
        quantity: parseInt(quantity)
      }
    }).then(function (updateCartItem) {
      return updateCartItem;
    }).catch(function (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') {
          throw new Error(`Cart item not found`);
        }
      }
      throw error;
    })
  }

  module.exports.updateMultipleCartItems = function updateMultipleCartItems(cartItems){
    return prisma.cart.updateMany({
        data : cartItems.map(function(cartItems){
            return {
                where : {
                    id : cartItems.id,
                    product_id : cartItems.product_id,
                },
                update : {
                    quantity : parseInt(cartItems.quantity)
                }
            }
        }).then (function (updatedCart){
            return updatedCart;
        }).catch(function (error){
            if(error instanceof Prisma.PrismaClientKnownRequestError){
                if(error.code === 'P2025'){
                    throw new Error(`These cart items not found.`);
                }
            }
        })
    })
  }

  module.exports.deleteSingleCartItem = function deleteSingleCartItem(cartItemId,cartId){
    return prisma.cart.delete({
        where : {
            id : cartId,
            product_id : cartItemId,
        }
    }).then(function (cart){

    }).catch(function(error){
        if(error instanceof Prisma.PrismaClientKnownRequestError){
            if(error.code === '2025'){
                throw new Error(`The item with id ${productId} is not found in the cart`);
            }
        }
        throw error;
    })
  }

  module.exports.deleteMultipleCartItems = function deleteMultipleCartItems(cartItems) {
    const deleteOperations = cartItems.map((cartItem) => ({
      where: {
        id: cartItem.id,
        product_id : cartItem.product_id,
      },
    }));
    return prisma.cart.deleteMany({
      where: {
        OR: deleteOperations,
      },
    }).then((carts) => {
      
    }).catch((error) => {
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === '2025') {
          throw new Error(`One or more items are not found in the cart`);
        }
      }
      throw error;
    });
  };

  module.exports.getAllCartItems = function getAllCartItems(cartId){
    return prisma.cart.findMany().then(function(modules){
        return modules;
    })
  }
  
  module.exports.getCartSummary = async function getCartSummary(memberid) {
    return prisma.cart.aggregate({
      include: {
        product: true, // include the related product data
      },
      _sum: {
        quantity: true,
        totalCheckoutPrice: {
          // calculate total checkout price based on product unitPrice
          _sum: ({ quantity, product }) => quantity * product.unitPrice,
        },
      },
      _count: {
        product_id: true,
      },
      where : {
        member_id : memberid
      }
    }).then((cartSummary) => {
      return {
        totalQuantity: cartSummary._sum.quantity || 0,
        totalCheckoutPrice: cartSummary._sum.totalCheckoutPrice || 0,
        totalUniqueProducts: cartSummary._count.product_id || 0,
      };
    }).catch((error) => {
      console.error("Error fetching cart summary:", error);
      throw error;
    });
  };