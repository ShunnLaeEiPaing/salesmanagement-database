const { query } = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR } = require('../errors');

const { PrismaClient, Prisma } = require('@prisma/client');
const prisma = new PrismaClient();

module.exports.createSingleItem = async function createSingleItem(memberId, productId, quantity) {
  try {
    const existingCartItem = await prisma.cart.findFirst({
      where: {
        member_id: parseInt(memberId),
        product_id: parseInt(productId),
      },
    });

    if (existingCartItem) {
      throw new Error(`The cart item for product ${productId} already exists`);
    }

    const cartItem = await prisma.cart.create({
      data: {
        member: {
          connect: {
            id: parseInt(memberId),
          },
        },
        product: {
          connect: {
            id: parseInt(productId),
          },
        },
        quantity: parseInt(quantity),
      },
    });

    return cartItem;
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      if (error.code === 'P2002') {
        throw new Error(`The cart item for member ${memberId} and product ${productId} already exists`);
      }
    }
    throw error;
  }
};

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

module.exports.updateSingleCartItem = function updateSingleCartItem(memberId, cartId, productId, quantity) {
  let cartItem;

  return prisma.cart.findFirst({
    where: {
      id: parseInt(cartId),
      member_id: memberId
    }
  })
    .then(function (cart) {
      if (!cart) {
        throw new Error(`Cart item not found or does not belong to the logged in user`);
      }
      return prisma.cart.findFirst({
        where: {
          id: parseInt(cartId),
          product_id: productId
        }
      });
    })
    .then(function (cartItem) {
      if (!cartItem) {
        throw new Error(`Product is not in the cart`);
      }
      return prisma.cart.update({
        where: {
          id: parseInt(cartId)
        },
        data: {
          quantity: parseInt(quantity),
        }
      });
    })
    .then(function (updateCartItem) {
      return updateCartItem;
    })
    .catch(function (error) {
      throw error;
    });
}

module.exports.updateMultipleCartItems = function updateMultipleCartItems(cartItems) {
  const ids = cartItems.map(item => parseInt(item.id));
  const productIds = cartItems.map(item => parseInt(item.product_id));
  return prisma.cart.findMany({
    where: {
      id: { in: ids },
      product_id: { in: productIds },
    },
  })
    .then(function (existingCartItems) {
      if (existingCartItems.length !== cartItems.length) {
        throw new Error(`Some cart items were not found or do not match the provided product IDs.`);
      }
      const updatePromises = cartItems.map(item => {
        return prisma.cart.update({
          where: { id: parseInt(item.id) },
          data: { quantity: parseInt(item.quantity) },
        });
      });

      return Promise.all(updatePromises);
    })
    .then(function (updatedCartItems) {
      return updatedCartItems;
    })
    .catch(function (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') {
          throw new Error(`One or more cart items were not found.`);
        }
      }
      throw error;
    });
};

module.exports.deleteSingleCartItem = function deleteSingleCartItem(memberId, cartId, productId) {
  let cartItem;

  return prisma.cart.findFirst({
    where: {
      id: parseInt(cartId),
      member_id: memberId
    }
  })
    .then(function (cart) {
      if (!cart) {
        throw new Error(`Cart item not found or does not belong to the logged in user`);
      }
      return prisma.cart.findFirst({
        where: {
          id: parseInt(cartId),
          product_id: parseInt(productId)
        }
      });
    })
    .then(function (cartItem) {
      if (!cartItem) {
        throw new Error(`Product is not in the cart`);
      }
      return prisma.cart.delete({
        where: {
          id: parseInt(cartId),
          product_id: parseInt(productId)
        }
      });
    })
    .then(function (deleteCartItem) {
      return deleteCartItem;
    })
    .catch(function (error) {
      throw error;
    });
}

module.exports.deleteMultipleCartItems = function deleteMultipleCartItems(cartItems) {
  const deleteConditions = cartItems.map((cartItem) => ({
    id: parseInt(cartItem.id),
    product_id: parseInt(cartItem.product_id),
  }));
  return prisma.cart.findMany({
    where: {
      OR: deleteConditions,
    },
  })
    .then((existingCartItems) => {
      if (existingCartItems.length !== cartItems.length) {
        throw new Error(`One or more items are not found in the cart`);
      }
      return prisma.cart.deleteMany({
        where: {
          OR: deleteConditions,
        },
      });
    })
    .then((result) => {
      return result;
    })
    .catch((error) => {
      if (error instanceof Prisma.PrismaClientKnownRequestError) {
        if (error.code === 'P2025') {
          throw new Error(`One or more items are not found in the cart`);
        }
      }
      throw error;
    });
};

module.exports.getAllCartItems = function getAllCartItems(memberId) {
  return prisma.cart.findMany({
    where: {
      member_id: memberId
    },
    select: {
      id: true,
      quantity: true,
      product: {
        select: {
          id: true,
          name: true,
          description: true,
          country: true,
          unitPrice: true
        }
      }
    }
  }).then(carts => {
    return carts.map(cart => {
      return {
        ...cart,
        total_price: cart.product.unitPrice * cart.quantity
      };
    });
  });
}

module.exports.getCartSummary = async function getCartSummary(memberid) {
  try {
    const cartSummary = await prisma.cart.aggregate({
      _sum: {
        quantity: true,
      },
      where: {
        member_id: memberid
      }
    });
    const distinctProductCount = await prisma.cart.findMany({
      where: {
        member_id: memberid
      },
      distinct: ['product_id'],
      select: {
        product_id: true
      }
    });

    const cartItems = await prisma.cart.findMany({
      where: {
        member_id: memberid
      },
      include: {
        product: {
          select: {
            unitPrice: true
          }
        }
      }
    });

    const totalCheckoutPrice = cartItems.reduce((total, item) => {
      return total + item.quantity * item.product.unitPrice;
    }, 0);

    return {
      totalQuantity: cartSummary._sum.quantity,
      totalDistinctProducts: distinctProductCount.length,
      totalCheckoutPrice: totalCheckoutPrice
    };
  } catch (error) {
    console.error("Error fetching cart summary:", error);
    throw error;
  }
};


module.exports.checkOutCart = function checkOutCart(cartItemsIds,memberId){
  const sql = 'CALL place_orders($1,$2,$3)';
  console.log('Placing orders with cart itmes IDs: ' ,cartItemsIds);

  return query(sql,[memberId,cartItemsIds,[]])
  .then(function(result){
    console.log(result);
    return result;
  })
  .catch(function(error){
    console.error("Error Placing orders: ", error);
    throw error;
  })
}